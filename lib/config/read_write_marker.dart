/// Domain equivalent of NIP-65 relay write/read permissions.
///
/// Kept independent of NDK so domain entities and use cases stay pure.
enum ReadWriteMarker {
  readOnly,
  writeOnly,
  readWrite;

  static ReadWriteMarker from({required bool read, required bool write}) {
    if (read) {
      return write ? ReadWriteMarker.readWrite : ReadWriteMarker.readOnly;
    }
    if (write) {
      return ReadWriteMarker.writeOnly;
    }
    throw ArgumentError('A relay must be readable or writable');
  }

  bool get isRead =>
      this == ReadWriteMarker.readOnly || this == ReadWriteMarker.readWrite;

  bool get isWrite =>
      this == ReadWriteMarker.writeOnly || this == ReadWriteMarker.readWrite;

  bool isPartialMatch(ReadWriteMarker other) =>
      isRead == other.isRead || isWrite == other.isWrite;
}
