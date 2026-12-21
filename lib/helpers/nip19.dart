import 'dart:convert';
import 'dart:typed_data';

import 'package:camelus/helpers/helpers.dart';
import 'package:camelus/helpers/tlv_helpers.dart';
import 'package:hex/hex.dart';

class Nprofile {
  final String pubkey;
  final List<String> relays;

  Nprofile({required this.pubkey, this.relays = const []});
}

class Nevent {
  final String eventId;
  final String? author;
  final int? kind;
  final List<String> relays;

  Nevent({
    required this.eventId,
    this.author,
    this.kind,
    this.relays = const [],
  });
}

class Nip19 {
  static String encodePubKey(String pubkey) {
    return Helpers.encodeBech32(pubkey, 'npub');
  }

  static String encodeNprofile({required String pubkey, List<String>? relays}) {
    final List<TLV> tlvList = [];
    // type 0: 32-byte pubkey
    final Uint8List pubkeyBytes = Uint8List.fromList(HEX.decode(pubkey));
    tlvList.add(TLV(type: 0, length: 32, value: pubkeyBytes));
    // type 1: relay URLs (UTF-8)
    if (relays != null) {
      for (final relay in relays) {
        final Uint8List relayBytes = Uint8List.fromList(utf8.encode(relay));
        tlvList.add(TLV(type: 1, length: relayBytes.length, value: relayBytes));
      }
    }
    final String dataHex = HEX.encode(TlvUtils.encode(tlvList));
    return Helpers.encodeBech32(dataHex, 'nprofile');
  }

  static String decode(String nip19String) {
    try {
      final List<String> result = Helpers().decodeBech32(nip19String);
      final String hexPayload = result[0];
      final String hrp = result[1];
      if (hexPayload.isEmpty || hrp.isEmpty) return '';

      if (hrp == 'npub' || hrp == 'nsec' || hrp == 'note') {
        return hexPayload;
      }

      // TLV entities: nprofile, nevent, naddr
      if (hrp == 'nprofile' || hrp == 'nevent' || hrp == 'naddr') {
        try {
          final Uint8List bytes = Uint8List.fromList(HEX.decode(hexPayload));
          final List<TLV> tlvList = TlvUtils.decode(bytes);
          for (final tlv in tlvList) {
            if (tlv.type == 0 && tlv.value.length == 32) {
              return HEX.encode(tlv.value);
            }
          }
          return '';
        } catch (_) {
          return '';
        }
      }

      return '';
    } catch (_) {
      return '';
    }
  }

  static Nprofile decodeNprofile(String value) {
    final List<String> result = Helpers().decodeBech32(value);
    final String hexPayload = result[0];
    final String hrp = result[1];
    if (hexPayload.isEmpty || hrp != 'nprofile') {
      throw ArgumentError('Invalid nprofile');
    }
    final Uint8List bytes = Uint8List.fromList(HEX.decode(hexPayload));
    final List<TLV> tlvList = TlvUtils.decode(bytes);
    String? pubkey;
    final List<String> relays = [];
    for (final tlv in tlvList) {
      if (tlv.type == 0 && tlv.value.length == 32) {
        pubkey = HEX.encode(tlv.value);
      } else if (tlv.type == 1) {
        try {
          relays.add(utf8.decode(tlv.value));
        } catch (_) {
          // skip invalid utf8
        }
      }
    }
    if (pubkey == null || pubkey.isEmpty) {
      throw ArgumentError('Missing pubkey in nprofile');
    }
    return Nprofile(pubkey: pubkey, relays: relays);
  }

  static Nevent decodeNevent(String value) {
    final List<String> result = Helpers().decodeBech32(value);
    final String hexPayload = result[0];
    final String hrp = result[1];
    if (hexPayload.isEmpty || hrp != 'nevent') {
      throw ArgumentError('Invalid nevent');
    }
    final Uint8List bytes = Uint8List.fromList(HEX.decode(hexPayload));
    final List<TLV> tlvList = TlvUtils.decode(bytes);
    String? eventId;
    String? author;
    int? kind;
    final List<String> relays = [];
    for (final tlv in tlvList) {
      if (tlv.type == 0 && tlv.value.length == 32) {
        eventId = HEX.encode(tlv.value);
      } else if (tlv.type == 1) {
        try {
          relays.add(utf8.decode(tlv.value));
        } catch (_) {
          // skip
        }
      } else if (tlv.type == 2 && tlv.value.length == 32) {
        author = HEX.encode(tlv.value);
      } else if (tlv.type == 3 && tlv.value.length == 4) {
        // 4-byte big-endian kind
        kind =
            (tlv.value[0] << 24) |
            (tlv.value[1] << 16) |
            (tlv.value[2] << 8) |
            tlv.value[3];
      }
    }
    if (eventId == null || eventId.isEmpty) {
      throw ArgumentError('Missing event id in nevent');
    }
    return Nevent(eventId: eventId, author: author, kind: kind, relays: relays);
  }
}
