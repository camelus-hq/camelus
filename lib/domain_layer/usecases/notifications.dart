import '../../config/default_relays.dart';
import '../entities/nostr_note.dart';
import '../entities/nostr_tag.dart';
import '../entities/notification_type_local.dart';
import '../repositories/notifications_repository.dart';
import 'inbox_outbox.dart';

class Notifications {
  static const int maxRelaySelection = 4;

  final NotificationsRepository _notificationsRepo;
  final String? _userPubkey;
  final InboxOutbox _inboxOutbox;

  Notifications({
    required NotificationsRepository notificationsRepository,
    required String? userPubkey,
    required InboxOutbox inboxOutbox,
  }) : _notificationsRepo = notificationsRepository,
       _userPubkey = userPubkey,
       _inboxOutbox = inboxOutbox;

  Future<bool> registerDevice({
    required String token,
    List<int>? kinds,
    List<String>? relays,
  }) async {
    if (_userPubkey == null) {
      throw Exception("cannot register device without signer");
    }

    final availableRelays = await getAvailableReadRelays();
    final chosenRelays = (relays != null && relays.isNotEmpty)
        ? relays
        : availableRelays;
    final readRelays = _dedupeRelays(chosenRelays)
        .take(maxRelaySelection)
        .toList();

    final kindTags = (kinds ?? [])
        .map((kind) => NostrTag(type: "kind", value: kind.toString()))
        .toList();

    final registrationNote = NostrNote(
      id: "",
      pubkey: _userPubkey,
      createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      kind: 0,
      content: "",
      sig: "",
      tags: [
        NostrTag(type: "challenge", value: token),
        ...readRelays.map((relayUrl) {
          return NostrTag(type: "relay", value: relayUrl);
        }),
        ...kindTags,
      ],
    );

    return _notificationsRepo.registerDevice(
      token: token,
      registrationNote: registrationNote,
    );
  }

  Future<List<String>> getAvailableReadRelays() async {
    final fallbackRelays = _defaultReadRelays();

    if (_userPubkey == null) {
      return fallbackRelays;
    }

    try {
      final nip65data = await _inboxOutbox.getNip65data(_userPubkey);

      if (nip65data == null) {
        return fallbackRelays;
      }

      final readRelays = nip65data.relays.entries
          .where((e) => e.value.isRead)
          .map((e) => e.key)
          .toList();

      return readRelays.isEmpty ? fallbackRelays : _dedupeRelays(readRelays);
    } catch (_) {
      return fallbackRelays;
    }
  }

  List<String> _defaultReadRelays() {
    return defaultAccountCreationRelays.entries
        .where((e) => e.value.isRead)
        .map((e) => e.key)
        .toList();
  }

  List<String> _dedupeRelays(List<String> relays) {
    final unique = <String>{};
    final result = <String>[];

    for (final relay in relays) {
      final normalized = relay.trim();
      if (normalized.isEmpty || unique.contains(normalized)) {
        continue;
      }
      unique.add(normalized);
      result.add(normalized);
    }

    return result;
  }

  Future<void> deleteNotification(int id) async {
    await _notificationsRepo.deleteNotification(id);
  }

  // show multiple
  int _getNotificationId() =>
      DateTime.now().millisecondsSinceEpoch.remainder(100000);

  Future<void> displayLocalAvatarNotification({
    required String title,
    required String body,
    required String avatarUrl,
    required String pubkey,

    /// e.g. new reply
    required NotificationTypeLocal type,
    String? threadIdentifier,
    String? payload,
    int? notificationId,
  }) {
    return _notificationsRepo.displayAvatarNotification(
      id: notificationId ?? _getNotificationId(),
      title: title,
      body: body,
      avatarUrl: avatarUrl,
      pubkey: pubkey,
      type: type,
      threadIdentifier: threadIdentifier,
      payload: payload,
    );
  }

  Future<void> displayGenericNotification({
    required String title,
    required String body,
    String? payload,
    int? notificationId,
  }) {
    return _notificationsRepo.displayGenericNotification(
      id: notificationId ?? _getNotificationId(),
      title: title,
      body: body,
      payload: payload,
    );
  }
}
