import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef NotificationTapHandler = void Function(String? payload);

final notificationTapHandlerProvider = Provider<NotificationTapHandlerRegistry>(
  (ref) => NotificationTapHandlerRegistry(),
);

/// Holds the navigation callback for notification taps.
///
/// The lifecycle layer registers the handler at startup; providers only invoke
/// it, so providers never need to import lifecycle code.
class NotificationTapHandlerRegistry {
  NotificationTapHandler? _handler;

  void setHandler(NotificationTapHandler handler) {
    _handler = handler;
  }

  void handle(String? payload) {
    _handler?.call(payload);
  }
}
