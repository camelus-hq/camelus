import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../domain_layer/usecases/get_nostr_lists.dart';
import '../../../providers/nostr_list_provider.dart';

final bookmarksProvider = Provider<GetNostrLists>((ref) {
  return ref.watch(nostrListProvider);
});
