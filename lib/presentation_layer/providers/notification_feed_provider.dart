import 'dart:developer';

import 'package:riverpod/riverpod.dart';
import 'package:rxdart/rxdart.dart';

import '../../domain_layer/entities/nostr_note.dart';

import 'package:ndk_core/shared/nips/nip19/nip19.dart';
import 'app_bar_provider/app_bottom_bar_provider.dart';
import 'db_app_provider.dart';
import 'get_notes_provider.dart';

// Provider for managing notification state
final notificationsStateProvider =
    NotifierProvider.family<NotificationsState, NotificationViewModel, String>(
      NotificationsState.new,
    );

class NotificationsState extends Notifier<NotificationViewModel> {
  final String userPubkey;
  NotificationsState(this.userPubkey);

  static const String subscriptionId = "notifications-sub";
  static const String notificationCutoffKey = "notifications-cutoff";

  @override
  NotificationViewModel build() {
    final notesP = ref.read(getNotesProvider);
    // Clean up when provider is disposed
    ref.onDispose(() async {
      await notesP.closeSubscription(subscriptionId);
    });

    _setupSubscription(userPubkey);

    return NotificationViewModel(
      timelineNotifications: [],
      newNotifications: [],
    );
  }

  // Integrate new notifications into the timeline
  void integrateNewNotifications() {
    _addTimelineNotifications(state.newNotifications);

    state = state.copyWith(newNotifications: []);

    ref
        .read(appBottomNavigationBarProvider.notifier)
        .resetNewNotesCountNotifications();
  }

  // Set up subscription for real-time notifications
  Future<void> _setupSubscription(String userPubkey) async {
    int cutoff = await _getCutoffTime();
    final notesP = ref.watch(getNotesProvider);

    final sub = notesP.genericNostrSubscription(
      since: cutoff,
      subscriptionId: subscriptionId,
      kinds: [1, 7, 6], // Text notes, reactions, reposts
      pTags: [userPubkey], // Notes mentioning the user
    );

    sub
        .bufferTime(const Duration(seconds: 1))
        .where((events) => events.isNotEmpty)
        .listen(_processNewNotifications);
  }

  // Process incoming notifications
  Future<void> _processNewNotifications(List<NostrNote> notes) async {
    // Filter notes that are interactions with the user's content
    // and convert them to notification objects
    final notifications = _convertToNotifications(notes, userPubkey);

    if (notifications.isNotEmpty) {
      _addNewNotifications(notifications);
    }
  }

  // Helper to convert notes to notification objects
  List<NostrNotification> _convertToNotifications(
    List<NostrNote> notes,
    String userPubkey,
  ) {
    return notes.map((note) {
      NotificationTypeFeed type;
      String? targetNoteId;

      final List<String> foundPubkeysContent = [];
      final exp = RegExp(
        r'nostr:(nprofile|npub)[a-zA-Z0-9]+',
        caseSensitive: false,
      );
      final List<String> foundProfiles = exp
          .allMatches(note.content)
          .map((match) => match.group(0)!)
          .toList();

      for (var profile in foundProfiles) {
        profile = profile.replaceFirst('nostr:', '');
        final String pubkey;
        if (profile.startsWith('nprofile')) {
          pubkey = Nip19.decodeNprofile(profile).pubkey;
          foundPubkeysContent.add(pubkey);
        } else if (profile.startsWith('npub')) {
          pubkey = Nip19.decode(profile);
          foundPubkeysContent.add(pubkey);
        }
      }

      if (note.kind == 7) {
        type = NotificationTypeFeed.reaction;
        targetNoteId = note.tags.firstWhere((tag) => tag.type == 'e').value;
      } else if (note.kind == 6) {
        type = NotificationTypeFeed.repost;
        targetNoteId = note.tags.firstWhere((tag) => tag.type == 'e').value;
      } else if (foundPubkeysContent.contains(userPubkey)) {
        type = NotificationTypeFeed.mention;
      } else if (note.getTagPubkeys.last.value == userPubkey) {
        /// find note id of reply
        for (final tag in note.tags) {
          if (tag.type == 'e' && tag.marker == 'reply') {
            targetNoteId = tag.value;
            break;
          }
        }
        type = NotificationTypeFeed.reply;
      } else if (note.getTagPubkeys
          .where((t) => t.value == userPubkey)
          .isNotEmpty) {
        type = NotificationTypeFeed.threadReply;
      } else {
        log(note.toString());
        type = NotificationTypeFeed.unknown;
      }

      return NostrNotification(
        id: note.id,
        createdAt: note.createdAt,
        type: type,
        sourceNote: note,
        targetNoteId: targetNoteId,
      );
    }).toList();
  }

  // Get the cutoff time for notifications
  Future<int> _getCutoffTime() async {
    final appDbP = ref.read(dbAppProvider);
    final lastFetch = await appDbP.read(notificationCutoffKey);
    return lastFetch != null
        ? int.parse(lastFetch)
        : DateTime.now().millisecondsSinceEpoch ~/ 1000;
  }

  // Save the current time as cutoff
  Future<void> _saveCutoffTime() async {
    final appDbP = ref.read(dbAppProvider);
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    await appDbP.save(key: notificationCutoffKey, value: now.toString());
  }

  // Load more older notifications
  Future<void> loadMore() async {
    int cutoff = await _getCutoffTime();
    await _saveCutoffTime();

    if (state.timelineNotifications.isNotEmpty) {
      cutoff = state.timelineNotifications.last.createdAt - 1;
    }

    final notesP = ref.watch(getNotesProvider);
    final notesStream = notesP.genericNostrQuery(
      requestId: "notifications-query",
      kinds: [1, 7, 6], // Text notes, reactions, reposts
      pTags: [userPubkey],
      limit: 10,
      until: cutoff,
    );

    // process notes
    notesStream
        .bufferTime(const Duration(milliseconds: 100))
        .where((events) => events.isNotEmpty)
        .listen((data) {
          final notifications = _convertToNotifications(data, userPubkey);
          _addTimelineNotifications(notifications);
        });

    final notes = await notesStream.toList();
    if (notes.isEmpty) {
      state = state.copyWith(endOfNotifications: true);
      return;
    }
  }

  // Add notifications to the timeline
  void _addTimelineNotifications(List<NostrNotification> notifications) {
    notifications = notifications.where((notification) {
      return !state.timelineNotifications.any(
        (element) => element.id == notification.id,
      );
    }).toList();

    state = state.copyWith(
      timelineNotifications: [...state.timelineNotifications, ...notifications]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
    );
  }

  // Add new notifications
  void _addNewNotifications(List<NostrNotification> notifications) {
    state = state.copyWith(
      newNotifications: [...state.newNotifications, ...notifications]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
    );

    ref
        .read(appBottomNavigationBarProvider.notifier)
        .updateNewNotesCountNotifications(state.newNotifications.length);
  }
}

// In notification_view_model.dart
class NotificationViewModel {
  final List<NostrNotification> timelineNotifications;
  final List<NostrNotification> newNotifications;
  final bool endOfNotifications;

  NotificationViewModel({
    required this.timelineNotifications,
    required this.newNotifications,
    this.endOfNotifications = false,
  });

  NotificationViewModel copyWith({
    List<NostrNotification>? timelineNotifications,
    List<NostrNotification>? newNotifications,
    bool? endOfNotifications,
  }) {
    return NotificationViewModel(
      timelineNotifications:
          timelineNotifications ?? this.timelineNotifications,
      newNotifications: newNotifications ?? this.newNotifications,
      endOfNotifications: endOfNotifications ?? this.endOfNotifications,
    );
  }
}

enum NotificationTypeFeed {
  reaction,
  reply,
  threadReply,
  repost,
  mention,
  unknown,
}

class NostrNotification {
  final String id;
  final int createdAt;
  final NotificationTypeFeed type;
  final NostrNote sourceNote;
  final String? targetNoteId; // ID of user's note that was interacted with

  NostrNotification({
    required this.id,
    required this.createdAt,
    required this.type,
    required this.sourceNote,
    this.targetNoteId,
  });
}
