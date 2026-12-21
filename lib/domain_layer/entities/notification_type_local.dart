/// Platform-independent description of a local notification channel.
///
/// The numeric values mirror Android `Importance`/`Priority` values so the
/// data layer can map them without leaking Flutter packages into the domain.
enum NotificationTypeLocal {
  chatMessage(
    channelId: 'chat_messages',
    channelName: 'Chat Messages',
    channelDescription: 'Notifications for direct chat messages',
    importanceValue: 4,
    priorityValue: 0,
  ),
  groupMessage(
    channelId: 'group_messages',
    channelName: 'Group Messages',
    channelDescription: 'Notifications for group chat messages',
    importanceValue: 3,
    priorityValue: 0,
  ),
  repost(
    channelId: 'repost',
    channelName: 'Repost',
    channelDescription: 'Notifications for reposts of your notes',
    importanceValue: 3,
    priorityValue: 0,
  ),
  mention(
    channelId: 'repost',
    channelName: 'Repost',
    channelDescription: 'Notifications for reposts of your notes',
    importanceValue: 3,
    priorityValue: 0,
  ),
  reply(
    channelId: 'reply',
    channelName: 'Reply',
    channelDescription: 'Reply to your notes',
    importanceValue: 3,
    priorityValue: 0,
  ),
  reaction(
    channelId: 'reactions',
    channelName: 'Reactions',
    channelDescription: 'Notifications for reactions to posts',
    importanceValue: 2,
    priorityValue: 0,
  ),
  other(
    channelId: 'other',
    channelName: 'Other',
    channelDescription: 'Other Nostr Notifications',
    importanceValue: 2,
    priorityValue: 0,
  );

  const NotificationTypeLocal({
    required this.channelId,
    required this.channelName,
    required this.channelDescription,
    required this.importanceValue,
    required this.priorityValue,
  });

  final String channelId;
  final String channelName;
  final String channelDescription;
  final int importanceValue;
  final int priorityValue;
}
