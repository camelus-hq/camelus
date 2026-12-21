/// Stored NIP-46 connection details.
///
/// Protocol-specific transport lives in the data layer; this entity only holds
/// the serialised state so the domain layer stays free of NDK imports.
class BunkerConnection {
  final String privateKey;
  final String remotePubkey;
  final List<String> relays;

  const BunkerConnection({
    required this.privateKey,
    required this.remotePubkey,
    required this.relays,
  });

  Map<String, dynamic> toJson() => {
    'privateKey': privateKey,
    'remotePubkey': remotePubkey,
    'relays': relays,
  };

  factory BunkerConnection.fromJson(Map<String, dynamic> json) {
    return BunkerConnection(
      privateKey: json['privateKey'] as String,
      remotePubkey: json['remotePubkey'] as String,
      relays: List<String>.from(json['relays'] as List),
    );
  }
}
