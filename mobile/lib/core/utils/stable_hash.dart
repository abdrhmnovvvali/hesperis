/// Deterministic 32-bit FNV-1a hash.
///
/// Use this (never `Object.hash` / `hashCode`) for seeds that must stay the
/// same across app launches: Dart randomizes those per isolate run.
int stableHash(Iterable<Object> parts) {
  var hash = 0x811c9dc5;
  for (final unit in parts.join('|').codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash;
}
