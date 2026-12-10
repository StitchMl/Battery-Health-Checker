/// A dated reading from Windows' system-wide capacity history.
class CapacitySample {
  final DateTime date;
  final int fullMwh;
  final int designMwh;
  const CapacitySample(this.date, this.fullMwh, this.designMwh);
}
