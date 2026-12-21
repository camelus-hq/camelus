class RelayConnectivityInfo {
  final String url;
  final bool isConnected;
  final String eventsRead;
  final String eventsWritten;
  final String connectionSource;

  const RelayConnectivityInfo({
    required this.url,
    required this.isConnected,
    required this.eventsRead,
    required this.eventsWritten,
    required this.connectionSource,
  });
}

class RelayMetadata {
  final String? icon;
  final String? name;
  final String? description;
  final String? contact;
  final String? privacyPolicy;
  final String? termsOfService;

  const RelayMetadata({
    this.icon,
    this.name,
    this.description,
    this.contact,
    this.privacyPolicy,
    this.termsOfService,
  });
}
