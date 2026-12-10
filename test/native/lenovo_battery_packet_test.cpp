#include "../../windows/runner/lenovo_battery_packet.h"

#include <array>
#include <cassert>

int main() {
  std::array<std::uint8_t, 84> bytes{};
  assert(!battery_checker::ReadLenovoDateWords(bytes.data(), bytes.size()));
  bytes[14] = 0xb9;
  bytes[15] = 0x0b;
  bytes[16] = 0xda;
  bytes[17] = 0x5a;
  bytes[18] = 0xe9;
  bytes[19] = 0x5c;
  assert(!battery_checker::ReadLenovoDateWords(bytes.data(), 19));
  const auto dates = battery_checker::ReadLenovoDateWords(bytes.data(), bytes.size());
  assert(dates && dates->manufactured == 0x5ada && dates->first_use == 0x5ce9);
  bytes[14] = 0xff;
  bytes[15] = 0xff;
  assert(!battery_checker::ReadLenovoDateWords(bytes.data(), bytes.size()));
}
