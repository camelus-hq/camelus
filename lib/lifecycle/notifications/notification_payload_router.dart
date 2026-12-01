import 'dart:convert';
import 'dart:developer' as developer;

import 'package:go_router/go_router.dart';

import '../../domain_layer/entities/nostr_note.dart';
import '../../main.dart';
import '../../presentation_layer/routing/route_paths.dart';

/// Handles navigation triggered by a local notification payload.
void processNotificationPayload(String? payload) {
  if (payload == null) {
    return;
  }

  final payloadJson = jsonDecode(payload);
  final routeTo = payloadJson['route'] as String?;

  if (payloadJson['kind'] == 1) {
    final nostrEventJson = jsonDecode(payloadJson['event']);
    final bool likleyDirectReply = payloadJson['likleyDirectReply'];
    final nostrEvent = NostrNote.fromJson(nostrEventJson);

    if (likleyDirectReply) {
      final replyId = nostrEvent.getDirectReply?.value;
      final rootId = nostrEvent.getRootReply?.value;

      GoRouter.of(navigatorKey.currentContext!).push(
        RoutePaths.status(
          pubkey: nostrEvent.pubkey,
          eventId: rootId ?? replyId ?? nostrEvent.id,
          scrollIntoView: replyId,
        ),
      );
    }
    return;
  }

  if (routeTo != null) {
    GoRouter.of(navigatorKey.currentContext!).push(routeTo);
  } else {
    developer.log("no route found in payload");
  }
}
