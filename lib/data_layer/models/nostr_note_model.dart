import 'package:ndk/entities.dart';

import '../../domain_layer/entities/nostr_note.dart';
import 'nostr_tag_model.dart';

class NostrNoteModel extends NostrNote {
  NostrNoteModel({
    required super.id,
    required super.pubkey,
    required super.createdAt,
    required super.kind,
    required super.content,
    required super.sig,
    required super.tags,
    super.sigValid,
    super.sources,
  });

  factory NostrNoteModel.fromJson(Map<String, dynamic> json) {
    return NostrNoteModel.fromEntity(NostrNote.fromJson(json));
  }

  factory NostrNoteModel.fromNDKEvent(Nip01Event nip01event) {
    // sanitize tags
    final sanitizedTags = nip01event.tags.where((tags) {
      // Assuming tags are in 'tags' key

      return tags.isNotEmpty;
    }).toList();

    final myTags = sanitizedTags
        .map((tag) => NostrTagModel.fromJson(tag))
        .toList();

    return NostrNoteModel(
      id: nip01event.id,
      pubkey: nip01event.pubKey,
      createdAt: nip01event.createdAt,
      kind: nip01event.kind,
      content: nip01event.content,
      sig: nip01event.sig ?? '',
      tags: myTags,
      sigValid: nip01event.validSig,
      sources: nip01event.sources,
    );
  }

  Nip01Event toNDKEvent() {
    return Nip01Event(
      id: id.isNotEmpty ? id : null,
      content: content,
      createdAt: createdAt,
      kind: kind,
      pubKey: pubkey,
      tags: tags.map((tag) => tag.toList()).toList(),
      sig: sig.isNotEmpty ? sig : null,
    );
  }

  factory NostrNoteModel.fromEntity(NostrNote nostrNote) {
    return NostrNoteModel(
      id: nostrNote.id,
      pubkey: nostrNote.pubkey,
      createdAt: nostrNote.createdAt,
      kind: nostrNote.kind,
      content: nostrNote.content,
      sig: nostrNote.sig,
      tags: nostrNote.tags,
      sigValid: nostrNote.sigValid,
      sources: nostrNote.sources,
    );
  }

  @override
  Map<String, dynamic> toJson() => super.toJson();
}
