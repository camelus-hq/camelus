import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain_layer/entities/relay_status.dart';
import 'ndk_provider.dart';

final relayConnectivityStreamProvider =
    Provider<Stream<List<RelayConnectivityInfo>>>((ref) {
      final ndk = ref.watch(ndkProvider);
      return ndk.connectivity.relayConnectivityChanges.map(
        (relays) => relays
            .map(
              (relay) => RelayConnectivityInfo(
                url: relay.url,
                isConnected: relay.isConnected,
                eventsRead: relay.stats.eventsRead.toString(),
                eventsWritten: relay.stats.eventsWritten.toString(),
                connectionSource: relay.relay.connectionSource.name,
              ),
            )
            .toList(),
      );
    });

final relayMetadataProvider = FutureProvider.autoDispose
    .family<RelayMetadata?, String>((ref, url) async {
      final ndk = ref.watch(ndkProvider);
      final info = await ndk.connectivity.getRelayInfo(url);
      if (info == null) return null;
      return RelayMetadata(
        icon: info.icon,
        name: info.name,
        description: info.description,
        contact: info.contact,
        privacyPolicy: info.privacyPolicy,
        termsOfService: info.termsOfService,
      );
    });
