import 'package:ndk/entities.dart' as ndk_entities;

import '../../domain_layer/entities/nip_65.dart';
import '../../config/read_write_marker.dart';

class Nip65Model extends Nip65 {
  Nip65Model({
    required super.createdAt,
    required super.pubKey,
    required super.relays,
  });

  ndk_entities.Nip65 toNdk() {
    return ndk_entities.Nip65(
      createdAt: createdAt,
      pubKey: pubKey,
      relays: _toNdkMarkers(relays),
    );
  }

  ndk_entities.UserRelayList toNdkUserRelayList() {
    return ndk_entities.UserRelayList(
      refreshedTimestamp: 0,
      createdAt: createdAt,
      pubKey: pubKey,
      relays: _toNdkMarkers(relays),
    );
  }

  factory Nip65Model.fromNdkUserRelayList(
    ndk_entities.UserRelayList userRelayList,
  ) {
    return Nip65Model(
      createdAt: userRelayList.createdAt,
      pubKey: userRelayList.pubKey,
      relays: _fromNdkMarkers(userRelayList.relays),
    );
  }

  factory Nip65Model.fromNdk(ndk_entities.Nip65 ndkNip65) {
    return Nip65Model(
      createdAt: ndkNip65.createdAt,
      pubKey: ndkNip65.pubKey,
      relays: _fromNdkMarkers(ndkNip65.relays),
    );
  }

  static Map<String, ndk_entities.ReadWriteMarker> _toNdkMarkers(
    Map<String, ReadWriteMarker> relays,
  ) {
    return relays.map((url, marker) => MapEntry(url, _toNdkMarker(marker)));
  }

  static ndk_entities.ReadWriteMarker _toNdkMarker(ReadWriteMarker marker) {
    switch (marker) {
      case ReadWriteMarker.readOnly:
        return ndk_entities.ReadWriteMarker.readOnly;
      case ReadWriteMarker.writeOnly:
        return ndk_entities.ReadWriteMarker.writeOnly;
      case ReadWriteMarker.readWrite:
        return ndk_entities.ReadWriteMarker.readWrite;
    }
  }

  static Map<String, ReadWriteMarker> _fromNdkMarkers(
    Map<String, ndk_entities.ReadWriteMarker> relays,
  ) {
    return relays.map((url, marker) => MapEntry(url, _fromNdkMarker(marker)));
  }

  static ReadWriteMarker _fromNdkMarker(ndk_entities.ReadWriteMarker marker) {
    switch (marker) {
      case ndk_entities.ReadWriteMarker.readOnly:
        return ReadWriteMarker.readOnly;
      case ndk_entities.ReadWriteMarker.writeOnly:
        return ReadWriteMarker.writeOnly;
      case ndk_entities.ReadWriteMarker.readWrite:
        return ReadWriteMarker.readWrite;
    }
  }
}
