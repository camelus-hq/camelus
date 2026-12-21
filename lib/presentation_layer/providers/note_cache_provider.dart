import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ndk/ndk.dart';

import '../../data_layer/models/nostr_note_model.dart';
import '../../domain_layer/entities/nostr_note.dart';
import 'ndk_provider.dart';

final noteCacheProvider = Provider<NoteCache>((ref) {
  final ndk = ref.watch(ndkProvider);
  return NoteCache(ndk: ndk);
});

/// Adapter that stores a domain note in NDK's event cache.
class NoteCache {
  final Ndk _ndk;

  NoteCache({required Ndk ndk}) : _ndk = ndk;

  void cacheNote(NostrNote note) {
    _ndk.config.cache.saveEvent(NostrNoteModel.fromEntity(note).toNDKEvent());
  }
}
