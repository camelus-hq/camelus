import 'package:camelus/domain_layer/entities/nostr_note.dart';
import 'package:camelus/domain_layer/entities/nostr_tag.dart';
import 'package:test/test.dart';

void main() {
  test('NostrNote JSON round-trips tags and sources', () {
    final note = NostrNote(
      id: 'event-id',
      pubkey: 'pubkey',
      createdAt: 1700000000,
      kind: 1,
      content: 'hello',
      sig: 'sig',
      tags: [
        NostrTag(type: 'e', value: 'root-id', marker: 'root'),
        NostrTag(type: 'p', value: 'author-pubkey'),
      ],
      sources: const ['wss://relay.example'],
    );

    final decoded = NostrNote.fromJson(note.toJson());

    expect(decoded.id, note.id);
    expect(decoded.pubkey, note.pubkey);
    expect(decoded.createdAt, note.createdAt);
    expect(decoded.kind, note.kind);
    expect(decoded.content, note.content);
    expect(decoded.sig, note.sig);
    expect(decoded.tags.length, 2);
    expect(decoded.tags.first.type, 'e');
    expect(decoded.tags.first.value, 'root-id');
    expect(decoded.tags.first.marker, 'root');
    // sources are transport metadata and are not part of the wire JSON
    expect(decoded.sources, isEmpty);
  });
}
