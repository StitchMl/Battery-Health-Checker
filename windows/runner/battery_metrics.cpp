#include "battery_metrics.h"

#include <windows.h>
#include <setupapi.h>
#include <poclass.h>
#include <powrprof.h>
#include <limits>

#include <flutter/standard_method_codec.h>

#include <cstdint>
#include <optional>
#include <vector>

namespace {
using flutter::EncodableMap;
using flutter::EncodableValue;

// GUID_DEVINTERFACE_BATTERY (Microsoft's battery device interface class).
constexpr GUID kBatteryInterface = {
    0x72631e54, 0x78a4, 0x11d0, {0xbc, 0xf7, 0x00, 0xaa, 0x00, 0xb7, 0xb3, 0x2a}};

struct DeviceList {
  HDEVINFO value;
  ~DeviceList() {
    if (value != INVALID_HANDLE_VALUE) SetupDiDestroyDeviceInfoList(value);
  }
};

struct BatteryHandle {
  HANDLE value;
  ~BatteryHandle() {
    if (value != INVALID_HANDLE_VALUE) CloseHandle(value);
  }
};

template <typename In, typename Out>
bool Query(HANDLE handle, DWORD ioctl, In& input, Out& output) {
  DWORD returned = 0;
  return DeviceIoControl(handle, ioctl, &input, static_cast<DWORD>(sizeof(input)),
                         &output, static_cast<DWORD>(sizeof(output)), &returned,
                         nullptr) &&
         returned == sizeof(output);
}

std::optional<BATTERY_MANUFACTURE_DATE> ReadManufactureDate() {
  const DeviceList devices{SetupDiGetClassDevsW(
      &kBatteryInterface, nullptr, nullptr, DIGCF_PRESENT | DIGCF_DEVICEINTERFACE)};
  if (devices.value == INVALID_HANDLE_VALUE) return std::nullopt;

  std::optional<BATTERY_MANUFACTURE_DATE> date;
  bool found = false;
  for (DWORD i = 0; i < 64; ++i) {
    SP_DEVICE_INTERFACE_DATA iface{};
    iface.cbSize = static_cast<DWORD>(sizeof(iface));
    if (!SetupDiEnumDeviceInterfaces(devices.value, nullptr, &kBatteryInterface,
                                     i, &iface)) {
      return GetLastError() == ERROR_NO_MORE_ITEMS ? date : std::nullopt;
    }

    DWORD bytes = 0;
    SetupDiGetDeviceInterfaceDetailW(devices.value, &iface, nullptr, 0, &bytes,
                                     nullptr);
    if (bytes < sizeof(SP_DEVICE_INTERFACE_DETAIL_DATA_W)) return std::nullopt;
    // Use aligned storage for the variable-length Windows structure.
    std::vector<std::uint64_t> buffer((static_cast<size_t>(bytes) + 7) / 8);
    auto* detail = reinterpret_cast<SP_DEVICE_INTERFACE_DETAIL_DATA_W*>(
        buffer.data());
    detail->cbSize = static_cast<DWORD>(sizeof(*detail));
    if (!SetupDiGetDeviceInterfaceDetailW(devices.value, &iface, detail, bytes,
                                         nullptr, nullptr)) {
      return std::nullopt;
    }

    const BatteryHandle battery{CreateFileW(
        detail->DevicePath, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE,
        nullptr, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, nullptr)};
    if (battery.value == INVALID_HANDLE_VALUE) return std::nullopt;
    ULONG wait = 0;
    BATTERY_QUERY_INFORMATION input{};
    if (!Query(battery.value, IOCTL_BATTERY_QUERY_TAG, wait, input.BatteryTag) ||
        input.BatteryTag == 0) {
      return std::nullopt;
    }
    BATTERY_INFORMATION info{};
    input.InformationLevel = BatteryInformation;
    if (!Query(battery.value, IOCTL_BATTERY_QUERY_INFORMATION, input, info)) {
      return std::nullopt;
    }
    if ((info.Capabilities & BATTERY_SYSTEM_BATTERY) == 0 ||
        (info.Capabilities & BATTERY_IS_SHORT_TERM) != 0) {
      continue;
    }
    // A report may select a different pack. Never attribute a date to an
    // ambiguous multi-battery system.
    if (found) return std::nullopt;
    found = true;
    BATTERY_MANUFACTURE_DATE value{};
    input.InformationLevel = BatteryManufactureDate;
    if (Query(battery.value, IOCTL_BATTERY_QUERY_INFORMATION, input, value)) {
      date = value;
    }
  }
  return std::nullopt;
}
}  // namespace

std::unique_ptr<flutter::MethodChannel<EncodableValue>> RegisterBatteryMetrics(
    flutter::BinaryMessenger* messenger) {
  auto channel = std::make_unique<flutter::MethodChannel<EncodableValue>>(
      messenger, "battery_checker/windows_metrics",
      &flutter::StandardMethodCodec::GetInstance());
  channel->SetMethodCallHandler([](const auto& call, auto result) {
    if (call.method_name() == "manufactureDate") {
      const auto date = ReadManufactureDate();
      if (!date) {
        result->Success();
      } else {
        result->Success(EncodableValue(EncodableMap{
            {EncodableValue("year"), EncodableValue(static_cast<int>(date->Year))},
            {EncodableValue("month"), EncodableValue(static_cast<int>(date->Month))},
            {EncodableValue("day"), EncodableValue(static_cast<int>(date->Day))},
        }));
      }
    } else if (call.method_name() == "powerStatus") {
      SYSTEM_POWER_STATUS status{};
      if (!GetSystemPowerStatus(&status)) {
        result->Success();
        return;
      }
      EncodableMap reading;
      if (status.ACLineStatus <= 1) {
        reading[EncodableValue("plugged")] = EncodableValue(status.ACLineStatus == 1);
      }
      if (status.SystemStatusFlag <= 1) {
        reading[EncodableValue("saver")] = EncodableValue(status.SystemStatusFlag == 1);
      }
      if (status.BatteryFlag != 255 && (status.BatteryFlag & 128) == 0) {
        reading[EncodableValue("charging")] = EncodableValue((status.BatteryFlag & 8) != 0);
        if (status.ACLineStatus == 0 &&
            status.BatteryLifeTime != static_cast<DWORD>(-1)) {
          reading[EncodableValue("seconds")] =
              EncodableValue(static_cast<int64_t>(status.BatteryLifeTime));
        }
      }
      SYSTEM_BATTERY_STATE battery{};
      if (CallNtPowerInformation(SystemBatteryState, nullptr, 0, &battery,
                                 static_cast<ULONG>(sizeof(battery))) == 0 &&
          battery.BatteryPresent) {
        // Rate is documented as LONG despite the DWORD declaration.
        const auto rate = static_cast<LONG>(battery.Rate);
        if (rate != std::numeric_limits<LONG>::min() && rate != -1 &&
            ((rate > 0 && battery.Charging && !battery.Discharging) ||
             (rate < 0 && battery.Discharging && !battery.Charging))) {
          reading[EncodableValue("rateMw")] =
              EncodableValue(static_cast<int64_t>(rate));
        }
      }
      result->Success(EncodableValue(reading));
    } else {
      result->NotImplemented();
    }
  });
  return channel;
}
