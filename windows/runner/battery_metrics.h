#ifndef RUNNER_BATTERY_METRICS_H_
#define RUNNER_BATTERY_METRICS_H_

#include <flutter/method_channel.h>

#include <memory>

std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>>
RegisterBatteryMetrics(flutter::BinaryMessenger* messenger);

#endif  // RUNNER_BATTERY_METRICS_H_
