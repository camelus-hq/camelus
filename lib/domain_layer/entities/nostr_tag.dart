// ignore_for_file: non_constant_identifier_names

class NostrTag {
  final String type;

  final String value;

  final String? recommendedRelay;

  final String? marker;

  NostrTag({
    required this.type,
    required this.value,
    this.recommendedRelay,
    this.marker,
  });

  factory NostrTag.fromJson(List<dynamic> json) {
    if (json.isEmpty) {
      throw ArgumentError('Invalid tag format: Tag cannot be empty');
    }

    return NostrTag(
      type: json[0].toString(),
      value: json.length > 1 ? json[1].toString() : '',
      recommendedRelay: json.length > 2 ? json[2]?.toString() : null,
      marker: json.length > 3 ? json[3]?.toString() : null,
    );
  }

  List<dynamic> toJson() => toList();

  List<String> toList() {
    List<String> raw = [type, value];

    if (marker != null && marker!.isNotEmpty) {
      raw.add(recommendedRelay ?? '');
      raw.add(marker!);
    } else if (recommendedRelay != null && recommendedRelay!.isNotEmpty) {
      raw.add(recommendedRelay!);
    }

    return raw;
  }

  @override
  String toString() {
    return 'NostrTag{type: $type, value: $value, recommended_relay: $recommendedRelay, marker: $marker}';
  }
}
