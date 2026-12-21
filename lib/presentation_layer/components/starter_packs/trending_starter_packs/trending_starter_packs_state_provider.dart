import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../domain_layer/entities/nostr_list.dart';
import '../../../providers/nostr_list_provider.dart';

class TrendingStarterPackState {
  final bool isLoading;
  final List<NostrSet> starterPacks;

  TrendingStarterPackState({
    required this.starterPacks,
    required this.isLoading,
  });

  TrendingStarterPackState copyWith({
    bool? isLoading,
    List<NostrSet>? starterPacks,
  }) {
    return TrendingStarterPackState(
      isLoading: isLoading ?? this.isLoading,
      starterPacks: starterPacks ?? this.starterPacks,
    );
  }
}

class TrendingStarterPackNotifier extends Notifier<TrendingStarterPackState> {
  @override
  TrendingStarterPackState build() {
    _loadData();
    return TrendingStarterPackState(isLoading: true, starterPacks: []);
  }

  Future<void> _loadData() async {
    final packs = await ref
        .read(nostrListProvider)
        .getTrendingStarterPacks(limit: 3);
    state = state.copyWith(isLoading: false, starterPacks: packs);
  }
}

final trendingStarterPacksStateProvider =
    NotifierProvider<TrendingStarterPackNotifier, TrendingStarterPackState>(
      TrendingStarterPackNotifier.new,
    );
