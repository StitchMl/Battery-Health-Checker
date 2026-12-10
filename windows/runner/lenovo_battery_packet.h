#ifndef RUNNER_LENOVO_BATTERY_PACKET_H_
#define RUNNER_LENOVO_BATTERY_PACKET_H_

#include <cstddef>
#include <cstdint>
#include <optional>

namespace battery_checker {

struct LenovoDateWords {
  std::uint16_t manufactured;
  std::uint16_t first_use;
};

// Battery-information response: little-endian 16-bit words aligned at
// offsets 14 (temperature), 16 (manufacture) and 18 (first use).
inline std::optional<LenovoDateWords> ReadLenovoDateWords(
    const std::uint8_t* bytes, std::size_t length) {
  if (!bytes || length < 20) return std::nullopt;
  const auto word = [bytes](std::size_t offset) {
    return static_cast<std::uint16_t>(
        static_cast<unsigned>(bytes[offset]) |
        (static_cast<unsigned>(bytes[offset + 1]) << 8));
  };
  const auto temperature = word(14);
  if (temperature < 2000 || temperature > 4500) return std::nullopt;
  return LenovoDateWords{word(16), word(18)};
}

}  // namespace battery_checker

#endif  // RUNNER_LENOVO_BATTERY_PACKET_H_
