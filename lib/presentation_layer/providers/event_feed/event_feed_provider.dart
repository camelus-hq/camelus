import 'dart:async';

import 'package:riverpod/riverpod.dart';
import 'package:rxdart/rxdart.dart';

import '../../../config/nostr_kinds.dart';
import '../../../domain_layer/entities/feed_event_view_model.dart';
import 'replies_tree.dart';
import '../../../helpers/helpers.dart';
import '../get_notes_provider.dart';

/// Riverpod NotifierProvider for managing the state of a specific event feed.
/// [String] represents the root event ID.
/// Provides an [EventFeedState] that holds the [FeedEventViewModel] for the given event.
final eventFeedStateProvider = NotifierProvider.autoDispose
    .family<EventFeedState, FeedEventViewModel, String>(EventFeedState.new);

/// The [EventFeedState] class is a state notifier for managing the feed state of an event.
/// It handles fetching, updating and cleaning up the data for a root note and its comments.
class EventFeedState extends Notifier<FeedEventViewModel> {
  final String rootEventId;
  EventFeedState(this.rootEventId);

  // Stream subscriptions for root note and comment notes.
  StreamSubscription? _rootNoteSub;
  StreamSubscription? _commentNotesSub;

  String threadId = "thr-${Helpers().getRandomString(10)}";

  /// Resets the state and disposes of active resources like stream subscriptions.
  Future<void> resetStateDispose() async {
    // Cancels the subscriptions to the streams if active.
    _commentNotesSub?.cancel();
    _rootNoteSub?.cancel();

    // Clears the subscriptions.
    _rootNoteSub = null;
    _commentNotesSub = null;
  }

  /// Called when the notifier is first built. Initializes the event feed and subscriptions.
  @override
  FeedEventViewModel build() {
    final notesP = ref.read(getNotesProvider);

    /// auto dispose delay
    final link = ref.keepAlive();
    Timer? timer;

    ref.onCancel(() {
      notesP.closeSubscription("replies-sub-$threadId");

      _commentNotesSub?.cancel();
      timer = Timer(Duration(minutes: 2), () => link.close());
    });
    ref.onResume(() {
      Future.microtask(() => _subNewNotes(rootEventId));
      timer?.cancel();
    });

    // Ensures that resources are cleaned up when the notifier is disposed.
    ref.onDispose(() {
      resetStateDispose();
      timer?.cancel();
    });

    // Performs the initial fetch for the root note and its replies.
    _initialFetch(rootEventId);

    // Returns the initial state of the event feed.
    return FeedEventViewModel(
      comments: [],
      unprocessedCommentsSet: {},
      rootNote: null,
    );
  }

  /// Fetches the root note and its replies for the given rootNoteId.
  void _initialFetch(String rootNoteId) {
    final notesP = ref.watch(getNotesProvider);
    // Subscribes to updates for the root note.

    _rootNoteSub = notesP.getNote(rootNoteId).listen((rootNote) {
      // Updates the root note in the state.
      state = state.copyWith(rootNote: rootNote);
    });

    // Subscribes to updates for the reply notes of the root note.
    final repliesStream = notesP.genericNostrQuery(
      requestId: "replies-${rootNoteId.substring(0, 12)}",
      eTags: [rootNoteId],
      kinds: [kTextNoteKind],
      //limit: 10,
    );

    repliesStream
        .bufferTime(const Duration(milliseconds: 700))
        .where((events) => events.isNotEmpty)
        .listen((replies) {
          final newSet = {...state.unprocessedCommentsSet, ...replies};

          state = state.copyWith(
            unprocessedCommentsSet: newSet,
            comments: RepliesTree.buildRepliesTree(
              rootNoteId: rootNoteId,
              replies: newSet.toList(), // avoids duplicates
            ),
          );
        })
        .onDone(() {
          /// setup subscription for new replies
          _subNewNotes(rootNoteId);
        });
  }

  /// Subcribes to new notes for the given root note ID.
  void _subNewNotes(String rootNoteId) {
    final notesP = ref.read(getNotesProvider);
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;

    // find oldest comment in unprocessedCommentsSet
    final oldestComment = state.unprocessedCommentsSet.isNotEmpty
        ? state.unprocessedCommentsSet.reduce(
            (a, b) => a.createdAt < b.createdAt ? a : b,
          )
        : null;

    final repliesStream = notesP.genericNostrSubscription(
      subscriptionId: "replies-sub-$threadId",
      eTags: [rootNoteId],
      kinds: [kTextNoteKind],
      since: oldestComment != null
          ? oldestComment.createdAt +
                1 // +1 to avoid duplicates
          : now,
    );
    _commentNotesSub = repliesStream
        .bufferTime(const Duration(seconds: 1))
        .where((events) => events.isNotEmpty)
        .listen((replies) {
          final newSet = {...state.unprocessedCommentsSet, ...replies};
          state = state.copyWith(
            unprocessedCommentsSet: newSet,
            comments: RepliesTree.buildRepliesTree(
              rootNoteId: rootNoteId,
              replies: newSet.toList(),
            ),
          );
        });
  }
}
