#include "battery_metrics.h"
#include "lenovo_battery_packet.h"

#include <windows.h>
#include <shellapi.h>
#include <setupapi.h>
#include <poclass.h>
#include <powrprof.h>
#include <limits>

#include <flutter/standard_method_codec.h>

#include <array>
#include <cstdint>
#include <cstring>
#include <string>
#include <variant>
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

struct SingleSystemBattery {
  std::optional<BATTERY_MANUFACTURE_DATE> manufacture;
};

std::optional<SingleSystemBattery> ReadSingleSystemBattery() {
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
      if (GetLastError() == ERROR_NO_MORE_ITEMS && found) {
        return SingleSystemBattery{date};
      }
      return std::nullopt;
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

bool IsLenovoSystem() {
  wchar_t maker[64] = {};
  DWORD size = static_cast<DWORD>(sizeof(maker));
  return RegGetValueW(HKEY_LOCAL_MACHINE,
                       LR"(HARDWARE\DESCRIPTION\System\BIOS)",
                       L"SystemManufacturer", RRF_RT_REG_SZ,
                       nullptr, maker, &size) == ERROR_SUCCESS &&
         CompareStringOrdinal(maker, -1, L"LENOVO", -1, TRUE) == CSTR_EQUAL;
}

std::optional<battery_checker::LenovoDateWords> ReadLenovoBatteryDates() {
  // Lenovo Energy Management battery information, not a settings command.
  constexpr DWORD kGetBatteryInformation = 0x83102138;
  const BatteryHandle driver{CreateFileW(LR"(\\.\EnergyDrv)", FILE_READ_DATA,
      FILE_SHARE_READ | FILE_SHARE_WRITE, nullptr, OPEN_EXISTING,
      FILE_ATTRIBUTE_NORMAL, nullptr)};
  if (driver.value == INVALID_HANDLE_VALUE) return std::nullopt;

  std::optional<battery_checker::LenovoDateWords> dates;
  for (DWORD slot : {0ul, 1ul, 2ul}) {
    std::array<std::uint8_t, 84> packet{};
    DWORD count = 0;
    if (!DeviceIoControl(driver.value, kGetBatteryInformation, &slot,
                         static_cast<DWORD>(sizeof(slot)), packet.data(),
                         static_cast<DWORD>(packet.size()), &count, nullptr) ||
        count > packet.size()) {
      continue;
    }
    const auto candidate = battery_checker::ReadLenovoDateWords(packet.data(), count);
    if (!candidate || (!candidate->manufactured && !candidate->first_use)) {
      continue;
    }
    if (dates && (dates->manufactured != candidate->manufactured ||
                  dates->first_use != candidate->first_use)) {
      return std::nullopt;
    }
    dates = candidate;
  }
  return dates;
}

EncodableMap CollectBatteryDates() {
  EncodableMap reading;
  const auto battery = ReadSingleSystemBattery();
  const bool lenovo = IsLenovoSystem();
  reading[EncodableValue("lenovo")] = EncodableValue(lenovo);
  if (!battery) return reading;  // Does not reliably identify a single pack.
  if (battery->manufacture) {
    const auto& d = *battery->manufacture;
    reading[EncodableValue("year")] = EncodableValue(static_cast<int>(d.Year));
    reading[EncodableValue("month")] = EncodableValue(static_cast<int>(d.Month));
    reading[EncodableValue("day")] = EncodableValue(static_cast<int>(d.Day));
  }
  if (lenovo) {
    const auto dates = ReadLenovoBatteryDates();
    if (dates) {
      reading[EncodableValue("manufacturePacked")] =
          EncodableValue(static_cast<int>(dates->manufactured));
      reading[EncodableValue("firstUsePacked")] =
          EncodableValue(static_cast<int>(dates->first_use));
    }
  }
  return reading;
}

// Documented DC power modes. Resolve exports dynamically so Windows 10
// and builds without these Windows 11 APIs can still start the app.
constexpr GUID kEfficiency = {0x961cc777, 0x2547, 0x4f9d,
    {0x81, 0x74, 0x7d, 0x86, 0x18, 0x1b, 0x8a, 0x7a}};
constexpr GUID kBalanced{};
constexpr GUID kPerformance = {0xded574b5, 0x45a0, 0x4f42,
    {0x87, 0x37, 0x46, 0x34, 0x5c, 0x09, 0xc2, 0x38}};

template <typename Proc>
Proc ResolvePowerProc(HMODULE module, const char* name) {
  const FARPROC address = GetProcAddress(module, name);
  if (!address) return nullptr;
  Proc proc = nullptr;
  static_assert(sizeof(proc) == sizeof(address));
  std::memcpy(&proc, &address, sizeof(proc));
  return proc;
}

struct BatteryModeApi {
  using Getter = DWORD (WINAPI*)(GUID*);
  using Setter = DWORD (WINAPI*)(const GUID*);
  Getter get = nullptr;
  Setter set = nullptr;
};

BatteryModeApi BatteryModeFunctions() {
  const HMODULE module = GetModuleHandleW(L"powrprof.dll");
  if (!module) return {};
  return {
      ResolvePowerProc<BatteryModeApi::Getter>(
          module, "PowerGetUserConfiguredDCPowerMode"),
      ResolvePowerProc<BatteryModeApi::Setter>(
          module, "PowerSetUserConfiguredDCPowerMode"),
  };
}

const GUID* BatteryModeGuid(const std::string& mode) {
  if (mode == "efficiency") return &kEfficiency;
  if (mode == "balanced") return &kBalanced;
  if (mode == "performance") return &kPerformance;
  return nullptr;
}

const char* ReadBatteryMode(const BatteryModeApi& api) {
  if (!api.get || !api.set) return nullptr;
  GUID mode{};
  if (api.get(&mode) != ERROR_SUCCESS) return nullptr;
  if (IsEqualGUID(mode, kEfficiency)) return "efficiency";
  if (IsEqualGUID(mode, kBalanced)) return "balanced";
  if (IsEqualGUID(mode, kPerformance)) return "performance";
  return nullptr;
}

const std::string* ModeArgument(const EncodableMap& args, const char* key) {
  const auto found = args.find(EncodableValue(key));
  if (found == args.end()) return nullptr;
  return std::get_if<std::string>(&found->second);
}

const char* SetBatteryMode(const EncodableValue* arguments) {
  if (!arguments) return "denied";
  const auto* args = std::get_if<EncodableMap>(arguments);
  if (!args) return "denied";
  const auto* expected = ModeArgument(*args, "expected");
  const auto* target = ModeArgument(*args, "target");
  if (!expected || !target || !BatteryModeGuid(*expected)) return "denied";
  const GUID* desired = BatteryModeGuid(*target);
  if (!desired || ((*expected == "efficiency") == (*target == "efficiency"))) {
    return "denied";
  }
  const auto api = BatteryModeFunctions();
  const char* current = ReadBatteryMode(api);
  if (!current) return "unsupported";
  if (*expected != current) return "changed";
  if (api.set(desired) != ERROR_SUCCESS) return "denied";
  const char* updated = ReadBatteryMode(api);
  if (!updated) return "unverified";
  return *target == updated ? "applied" : "changed";
}

// Open only the installed Windows console, with no supplied script, and
// let Windows request consent. The Battery Checker process stays unprivileged.
bool OpenAdminPowerShell() {
  wchar_t directory[MAX_PATH] = {};
  const UINT length = GetSystemDirectoryW(directory, MAX_PATH);
  if (!length || length >= MAX_PATH) return false;
  const std::wstring executable = std::wstring(directory, length) +
      LR"(\WindowsPowerShell\v1.0\powershell.exe)";
  const auto status = ShellExecuteW(nullptr, L"runas", executable.c_str(),
                                    L"-NoProfile -NoLogo", directory, SW_SHOWNORMAL);
  return reinterpret_cast<INT_PTR>(status) > 32;
}

}  // namespace

std::unique_ptr<flutter::MethodChannel<EncodableValue>> RegisterBatteryMetrics(
    flutter::BinaryMessenger* messenger) {
  auto channel = std::make_unique<flutter::MethodChannel<EncodableValue>>(
      messenger, "battery_checker/windows_metrics",
      &flutter::StandardMethodCodec::GetInstance());
  channel->SetMethodCallHandler([](const auto& call, auto result) {
    if (call.method_name() == "batteryDates") {
      result->Success(EncodableValue(CollectBatteryDates()));
    } else if (call.method_name() == "systemSupply") {
      SYSTEM_POWER_CAPABILITIES capabilities{};
      SYSTEM_POWER_STATUS status{};
      const bool caps_ok = GetPwrCapabilities(&capabilities) != FALSE;
      const bool status_ok = GetSystemPowerStatus(&status) != FALSE;
      const bool status_known = status_ok && status.BatteryFlag != 255;
      const bool status_has_battery = status_known &&
                                      (status.BatteryFlag & 128) == 0;
      const char* kind = "unknown";
      if (caps_ok && ((capabilities.SystemBatteriesPresent &&
                      capabilities.BatteriesAreShortTerm) ||
                     (capabilities.UpsPresent &&
                      !capabilities.SystemBatteriesPresent))) {
        kind = "ups";
      } else if (caps_ok && capabilities.SystemBatteriesPresent) {
        kind = "battery";
      } else if ((status_known && !status_has_battery) ||
                 (caps_ok && !status_has_battery)) {
        kind = "mains";
      }
      EncodableMap reading;
      reading[EncodableValue("kind")] = EncodableValue(kind);
      if (status_ok && status.ACLineStatus <= 1) {
        reading[EncodableValue("plugged")] = EncodableValue(status.ACLineStatus == 1);
      }
      if (status_has_battery) {
        if (status.BatteryLifePercent <= 100) {
          reading[EncodableValue("percent")] =
              EncodableValue(static_cast<int32_t>(status.BatteryLifePercent));
        }
        if (status.ACLineStatus == 0 &&
            status.BatteryLifeTime != static_cast<DWORD>(-1)) {
          reading[EncodableValue("seconds")] =
              EncodableValue(static_cast<int64_t>(status.BatteryLifeTime));
        }
      }
      result->Success(EncodableValue(reading));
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
    } else if (call.method_name() == "readBatteryPowerMode") {
      const auto mode = ReadBatteryMode(BatteryModeFunctions());
      if (mode) {
        result->Success(EncodableValue(mode));
      } else {
        result->Success();
      }
    } else if (call.method_name() == "setBatteryPowerMode") {
      result->Success(EncodableValue(SetBatteryMode(call.arguments())));
    } else if (call.method_name() == "openAdminPowerShell") {
      result->Success(EncodableValue(OpenAdminPowerShell()));
    } else {
      result->NotImplemented();
    }
  });
  return channel;
}
