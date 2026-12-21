import 'read_write_marker.dart';

List<String> camelusBootstrapRelays = [
  "wss://nos.lol",
  "wss://relay.damus.io",
  "wss://relay.snort.social",
  "wss://relay.mostr.pub",
  "wss://relay.camelus.app",
];

final Map<String, ReadWriteMarker> defaultAccountCreationRelays = {
  // read
  "wss://nostr.wine": ReadWriteMarker.readOnly,
  "wss://relay.mostr.pub": ReadWriteMarker.readOnly,
  "wss://pyramid.fiatjaf.com": ReadWriteMarker.readOnly,
  // read write
  "wss://relay.damus.io": ReadWriteMarker.readWrite,
  "wss://nos.lol": ReadWriteMarker.readWrite,
  "wss://relay.snort.social": ReadWriteMarker.readWrite,
};
