/// Normalize a source-reported library date, never a local scan/file date.
int? libraryAddedIsoMillis(Object? value) {
  if (value is! String) return null;
  final text = value.trim();
  // Require an offset so the result does not depend on the device time zone.
  if (!_timestampWithZone.hasMatch(text)) return null;
  final millis = DateTime.tryParse(text)?.millisecondsSinceEpoch;
  return millis != null && millis > 0 && millis <= _lastUnixSecond * 1000 + 999
      ? millis
      : null;
}

final _timestampWithZone = RegExp(
  r'^\d{4}-\d{2}-\d{2}[Tt ]\d{2}:\d{2}:\d{2}(?:[.,]\d+)?(?:[Zz]|[+-]\d{2}:?\d{2})$',
);

// Upper bound for a four-digit ISO year. Also rejects milliseconds in a field
// that the provider documents in seconds.
const _lastUnixSecond = 253402300799;

int? libraryAddedUnixSecondsMillis(Object? value) {
  final seconds = switch (value) {
    int n => n,
    String s => int.tryParse(s),
    _ => null,
  };
  return seconds != null && seconds > 0 && seconds <= _lastUnixSecond
      ? seconds * 1000
      : null;
}
