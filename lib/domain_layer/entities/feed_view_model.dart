import 'nostr_note.dart';

enum FeedPaginationState {
  idle,
  loading,
  endOfFeed,
}

class FeedViewModel {
  final List<NostrNote> timelineRootNotes;
  final List<NostrNote> newRootNotes;

  final List<NostrNote> timelineRootAndReplyNotes;
  final List<NostrNote> newRootAndReplyNotes;

  final FeedPaginationState paginationState;

  bool get endOfRootNotes => paginationState == FeedPaginationState.endOfFeed;
  bool get isLoadingMore => paginationState == FeedPaginationState.loading;

  const FeedViewModel({
    required this.timelineRootNotes,
    required this.newRootNotes,
    required this.timelineRootAndReplyNotes,
    required this.newRootAndReplyNotes,
    this.paginationState = FeedPaginationState.idle,
  });

  FeedViewModel copyWith({
    List<NostrNote>? timelineRootNotes,
    List<NostrNote>? newRootNotes,
    List<NostrNote>? timelineRootAndReplyNotes,
    List<NostrNote>? newRootAndReplyNotes,
    FeedPaginationState? paginationState,
  }) {
    return FeedViewModel(
      timelineRootNotes: timelineRootNotes ?? this.timelineRootNotes,
      newRootNotes: newRootNotes ?? this.newRootNotes,
      timelineRootAndReplyNotes:
          timelineRootAndReplyNotes ?? this.timelineRootAndReplyNotes,
      newRootAndReplyNotes: newRootAndReplyNotes ?? this.newRootAndReplyNotes,
      paginationState: paginationState ?? this.paginationState,
    );
  }
}
