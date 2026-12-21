import 'dart:async';

import 'package:ndk/ndk.dart';
import 'package:riverpod/riverpod.dart';

import '../../config/app_trusted_assertions.dart';
import 'ndk_provider.dart';

/// Parameters for event metrics query
/// Results are cached per unique parameter combination
class EventMetricsParams {
  final String eventId;
  final Set<Nip85Metric>? metrics;
  final List<Nip85ProviderConfig>? providers;

  const EventMetricsParams({
    required this.eventId,
    this.metrics,
    this.providers = APP_DEFAULT_NIP85_PROVIDERS,
  });

  /// Metrics rendered on a note card.
  const EventMetricsParams.noteCard({required String eventId})
    : this(
        eventId: eventId,
        metrics: const {
          Nip85Metric.commentCount,
          Nip85Metric.repostCount,
          Nip85Metric.reactionCount,
        },
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EventMetricsParams &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId &&
          _setEquals(metrics, other.metrics) &&
          _listEquals(providers, other.providers);

  @override
  int get hashCode =>
      Object.hash(eventId, _setHash(metrics), _listHash(providers));

  static bool _setEquals<T>(Set<T>? a, Set<T>? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null || a.length != b.length) return false;
    for (final value in a) {
      if (!b.contains(value)) return false;
    }
    return true;
  }

  static bool _listEquals<T>(List<T>? a, List<T>? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null || a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static int _setHash<T>(Set<T>? values) {
    if (values == null) return 0;
    return Object.hashAllUnordered(values);
  }

  static int _listHash<T>(List<T>? values) {
    if (values == null) return 0;
    return Object.hashAll(values);
  }
}

class UserMetricsParams {
  final String pubkey;
  final Set<Nip85Metric>? metrics;
  final List<Nip85ProviderConfig>? providers;

  const UserMetricsParams({
    required this.pubkey,
    this.metrics,
    this.providers = APP_DEFAULT_NIP85_PROVIDERS,
  });

  /// Metrics rendered on a profile page.
  const UserMetricsParams.profile({required String pubkey})
    : this(
        pubkey: pubkey,
        metrics: const {
          Nip85Metric.rank,
          Nip85Metric.postCount,
          Nip85Metric.followers,
        },
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserMetricsParams &&
          runtimeType == other.runtimeType &&
          pubkey == other.pubkey;

  @override
  int get hashCode => pubkey.hashCode;
}

List<Nip85TrustedProvider>? _toNdkProviders(
  List<Nip85ProviderConfig>? providers,
) {
  if (providers == null) return null;
  return providers
      .map((provider) {
        final metric = Nip85Metric.fromTagName(provider.metric);
        if (metric == null) return null;
        return Nip85TrustedProvider(
          kind: provider.kind,
          metric: metric,
          pubkey: provider.pubkey,
          relay: provider.relay,
        );
      })
      .whereType<Nip85TrustedProvider>()
      .toList();
}

/// Provider for getting event metrics from NIP-85 trusted assertions
/// Results are streamed per unique parameter combination
///
/// Usage:
/// ```dart
/// final metricsFiltered = ref.watch(eventMetricsProvider(
///   EventMetricsParams(
///     eventId: 'event-id',
///     metrics: {Nip85Metric.zapAmount, Nip85Metric.repostCount},
///   ),
/// ));
/// ```
final eventMetricsProvider = StreamProvider.autoDispose
    .family<Nip85EventMetrics, EventMetricsParams>((ref, params) {
      final link = ref.keepAlive();
      Timer? timer;

      ref.onCancel(() {
        timer = Timer(const Duration(minutes: 1), () => link.close());
      });
      ref.onResume(() {
        timer?.cancel();
      });

      final ndk = ref.watch(ndkProvider);

      // ignore: experimental_member_use
      return ndk.ta.streamEventMetrics(
        params.eventId,
        metrics: params.metrics,
        providers: _toNdkProviders(params.providers),
      );
    });

final userMetricsProvider = StreamProvider.autoDispose
    .family<Nip85UserMetrics, UserMetricsParams>((ref, params) {
      final link = ref.keepAlive();
      Timer? timer;

      ref.onCancel(() {
        timer = Timer(const Duration(minutes: 1), () => link.close());
      });
      ref.onResume(() {
        timer?.cancel();
      });

      final ndk = ref.watch(ndkProvider);

      // ignore: experimental_member_use
      return ndk.ta.streamUserMetrics(
        params.pubkey,
        metrics: params.metrics,
        providers: _toNdkProviders(params.providers),
      );
    });
