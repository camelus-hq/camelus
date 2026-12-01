import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rxdart/rxdart.dart';
import 'dart:async';

import '../../domain_layer/entities/feed_filter.dart';
import '../../domain_layer/entities/feed_view_model.dart';
import '../../domain_layer/entities/nostr_note.dart';
import 'db_app_provider.dart';
import 'get_notes_provider.dart';
import 'inbox_outbox_provider.dart';

// Provider for managing state related to generic feed
final genericFeedStateProvider = NotifierProvider.autoDispose
    .family<GenericFeedState, FeedViewModel, FeedFilter>(GenericFeedState.new);

// State management for a generic feed
class GenericFeedState extends Notifier<FeedViewModel> {
  final FeedFilter feedFilter;
  GenericFeedState(this.feedFilter);

  StreamSubscription<List<NostrNote>>? _freshNotesSubscription;
  StreamSubscription<List<NostrNote>>? _timelineSubscription;

  final Set<String> _timelineRootIds = {};
  final Set<String> _timelineAllIds = {};
  final Set<String> _newRootIds = {};
  final Set<String> _newAllIds = {};

  @override
  FeedViewModel build() {
    final notesP = ref.read(getNotesProvider);

    // Auto dispose delay - 5 minutes
    final link = ref.keepAlive();
    Timer? timer;

    ref.onCancel(() {
      timer = Timer(Duration(minutes: 5), () => link.close());
    });

    ref.onResume(() {
      timer?.cancel();
    });

    // Ensures resources are cleaned up when provider is disposed
    ref.onDispose(() {
      _freshNotesSubscription?.cancel();
      _timelineSubscription?.cancel();
      unawaited(notesP.closeSubscription("sub-${feedFilter.feedId}"));
      timer?.cancel();
    });
    _setupSubscription(feedFilter); // Initialize data subscription

    return const FeedViewModel(
      timelineRootNotes: [],
      newRootNotes: [],
      timelineRootAndReplyNotes: [],
      newRootAndReplyNotes: [],
    );
  }

  // Integrates new notes into the timeline in a single state update
  void integrateNewNotes() {
    if (state.newRootNotes.isEmpty && state.newRootAndReplyNotes.isEmpty) {
      return;
    }

    final addedRoot = <NostrNote>[];
    for (final note in state.newRootNotes) {
      if (_timelineRootIds.add(note.id)) {
        addedRoot.add(note);
      }
    }

    final addedAll = <NostrNote>[];
    for (final note in state.newRootAndReplyNotes) {
      if (_timelineAllIds.add(note.id)) {
        addedAll.add(note);
      }
    }

    _newRootIds.clear();
    _newAllIds.clear();

    final nextRoot = addedRoot.isEmpty
        ? state.timelineRootNotes
        : ([...state.timelineRootNotes, ...addedRoot]
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));

    final nextAll = addedAll.isEmpty
        ? state.timelineRootAndReplyNotes
        : ([...state.timelineRootAndReplyNotes, ...addedAll]
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));

    state = state.copyWith(
      timelineRootNotes: nextRoot,
      timelineRootAndReplyNotes: nextAll,
      newRootNotes: const [],
      newRootAndReplyNotes: const [],
    );
  }

  // Sets up a subscription to listen for feed updates
  Future<void> _setupSubscription(FeedFilter filter) async {
    int cutoff = await _getCutoffTime(filter.feedId); // Fetch the cutoff time
    if (!ref.mounted) return;

    if (filter.authors != null && filter.authors!.isNotEmpty) {
      final inboxOutboxP = ref.read(inboxOutboxProvider);
      await inboxOutboxP.updateCache(filter.authors!, forceRefresh: false);
      if (!ref.mounted) return;
    }

    final notesP = ref.read(getNotesProvider);
    final sub = notesP.genericNostrSubscription(
      since: cutoff,
      subscriptionId: "sub-${filter.feedId}",
      kinds: filter.kinds,
      authors: filter.authors,
      eTags: filter.eTags,
      tTags: filter.tTags,
      search: filter.search,
    );

    // Buffer notes for processing in batches
    _freshNotesSubscription?.cancel();
    _freshNotesSubscription = sub
        .bufferTime(const Duration(seconds: 1))
        .where((events) => events.isNotEmpty)
        .listen(_processFreshNotes);
  }

  // Processes incoming fresh notes in a single state update
  void _processFreshNotes(List<NostrNote> networkNotes) {
    if (!ref.mounted) return;

    final addedRoot = <NostrNote>[];
    final addedAll = <NostrNote>[];

    for (final note in networkNotes) {
      if (!_timelineAllIds.contains(note.id) && _newAllIds.add(note.id)) {
        addedAll.add(note);
      }
      if (note.isRoot &&
          !_timelineRootIds.contains(note.id) &&
          _newRootIds.add(note.id)) {
        addedRoot.add(note);
      }
    }

    if (addedRoot.isEmpty && addedAll.isEmpty) return;

    state = state.copyWith(
      newRootNotes: addedRoot.isEmpty
          ? state.newRootNotes
          : ([...state.newRootNotes, ...addedRoot]
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt))),
      newRootAndReplyNotes: addedAll.isEmpty
          ? state.newRootAndReplyNotes
          : ([...state.newRootAndReplyNotes, ...addedAll]
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt))),
    );
  }

  // Fetches the cutoff time to separate old and new notes
  Future<int> _getCutoffTime(String feedId) async {
    final appDbP = ref.read(dbAppProvider);
    final lastFetch = await appDbP.read('feed-$feedId');
    return lastFetch != null
        ? int.parse(lastFetch)
        : DateTime.now().millisecondsSinceEpoch ~/ 1000;
  }

  // Saves the current cutoff time
  Future<void> _saveCutoffTime(String feedId) async {
    final appDbP = ref.read(dbAppProvider);
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    await appDbP.save(key: 'feed-$feedId', value: now.toString());
  }

  // Fetches network notes based on the filter and cutoff time
  Stream<NostrNote> _fetchNetworkNotes(
    FeedFilter filter,
    int cutoff, {
    int? limit,
  }) {
    final notesP = ref.read(getNotesProvider);
    return notesP.genericNostrQuery(
      requestId: "q-${filter.feedId}",
      kinds: filter.kinds,
      authors: filter.authors,
      eTags: filter.eTags,
      tTags: filter.tTags,
      limit: limit,
      until: cutoff,
      search: filter.search,
    );
  }

  // Processes timeline notes and updates the state in a single mutation
  void _processTimelineNotes(List<NostrNote> networkNotes) {
    if (!ref.mounted) return;

    final addedRoot = <NostrNote>[];
    final addedAll = <NostrNote>[];

    for (final note in networkNotes) {
      if (_timelineAllIds.add(note.id)) {
        addedAll.add(note);
      }
      if (note.isRoot && _timelineRootIds.add(note.id)) {
        addedRoot.add(note);
      }
    }

    if (addedRoot.isEmpty && addedAll.isEmpty) return;

    state = state.copyWith(
      timelineRootNotes: addedRoot.isEmpty
          ? state.timelineRootNotes
          : ([...state.timelineRootNotes, ...addedRoot]
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt))),
      timelineRootAndReplyNotes: addedAll.isEmpty
          ? state.timelineRootAndReplyNotes
          : ([...state.timelineRootAndReplyNotes, ...addedAll]
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt))),
    );
  }

  // Loads more notes for infinite scrolling
  Future<void> loadMore() async {
    if (!ref.mounted) return;
    if (state.paginationState != FeedPaginationState.idle) return;

    state = state.copyWith(paginationState: FeedPaginationState.loading);

    try {
      int cutoff;
      if (state.timelineRootAndReplyNotes.isNotEmpty) {
        cutoff = state.timelineRootAndReplyNotes.last.createdAt - 1;
      } else {
        cutoff = await _getCutoffTime(feedFilter.feedId);
        if (!ref.mounted) return;
        unawaited(_saveCutoffTime(feedFilter.feedId));
      }

      final rootNotesBeforeCount = state.timelineRootNotes.length;
      final allNotesBeforeCount = state.timelineRootAndReplyNotes.length;
      var receivedAny = false;

      final networkNotesStream = _fetchNetworkNotes(
        feedFilter,
        cutoff,
        limit: 10,
      );

      final completer = Completer<void>();
      await _timelineSubscription?.cancel();
      _timelineSubscription = networkNotesStream
          .bufferTime(const Duration(milliseconds: 100))
          .where((events) => events.isNotEmpty)
          .listen(
            (events) {
              receivedAny = true;
              _processTimelineNotes(events);
            },
            onError: (_) {
              if (!completer.isCompleted) completer.complete();
            },
            onDone: () {
              if (!completer.isCompleted) completer.complete();
            },
          );

      await completer.future;
      if (!ref.mounted) return;

      final noNewNotes = !receivedAny ||
          (feedFilter.showRootNotesOnly
              ? state.timelineRootNotes.length == rootNotesBeforeCount
              : state.timelineRootAndReplyNotes.length == allNotesBeforeCount);

      state = state.copyWith(
        paginationState: noNewNotes
            ? FeedPaginationState.endOfFeed
            : FeedPaginationState.idle,
      );
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(paginationState: FeedPaginationState.idle);
      }
    }
  }
}
