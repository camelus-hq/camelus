import 'package:apipod_client/apipod_client.dart' as sp;

import '../../domain_layer/entities/bloom_filter_data.dart';
import '../../domain_layer/entities/nostr_note.dart';
import '../../domain_layer/repositories/moderation_repository.dart';
import '../data_sources/dart_ndk_source.dart';
import '../data_sources/serverpod_data_source.dart';
import '../models/bloom_filter_data_model.dart';
import '../models/nostr_note_model.dart';

class ModerationRepositoryImpl implements ModerationRepository {
  final ServerpodDataSource server;
  final DartNdkSource dartNdkSource;

  ModerationRepositoryImpl({required this.server, required this.dartNdkSource});

  @override
  Future<BloomFilterData?> fetchBloomFilterProfiles() async {
    final sp.BloomFilterData? data = await server.client.moderation
        .getProfileBloomFilter();
    if (data == null) {
      return null;
    }

    return BloomFilterDataModel.fromServerpod(data);
  }

  @override
  Future<BloomFilterData?> fetchBloomFilterEvents() async {
    final sp.BloomFilterData? data = await server.client.moderation
        .getEventBloomFilter();
    if (data == null) {
      return null;
    }

    return BloomFilterDataModel.fromServerpod(data);
  }

  @override
  Future<String> reportToCamelus(NostrNote report) {
    final NostrNoteModel model = NostrNoteModel.fromEntity(report);
    final ndkEvent = model.toNDKEvent();
    return server.client.moderation.report(ndkEvent);
  }

  @override
  Future<NostrNote> signReport(NostrNote report) async {
    final ndkEvent = NostrNoteModel.fromEntity(report).toNDKEvent();
    await dartNdkSource.dartNdk.accounts.sign(ndkEvent);
    return NostrNoteModel.fromNDKEvent(ndkEvent);
  }
}
