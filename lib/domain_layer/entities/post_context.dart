import 'nostr_note.dart';

class PostContext {
  final NostrNote replyToNote;
  final List<String> relays;

  const PostContext({required this.replyToNote, this.relays = const []});
}
