/// In-app notification stored in SQLite.
class AppNotification {
  final int? id;
  final String type; // 'reminder' | 'goal' | 'insight' | 'streak'
  final String title;
  final String message;
  final bool isRead;
  final DateTime createdAt;
  final Map<String, dynamic>? metadata;

  const AppNotification({
    this.id,
    required this.type,
    required this.title,
    required this.message,
    this.isRead = false,
    required this.createdAt,
    this.metadata,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'type': type,
        'title': title,
        'message': message,
        'is_read': isRead ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
        'metadata': metadata != null ? _encodeMetadata(metadata!) : null,
      };

  factory AppNotification.fromMap(Map<String, dynamic> map) => AppNotification(
        id: map['id'] as int?,
        type: map['type'] as String,
        title: map['title'] as String,
        message: map['message'] as String,
        isRead: (map['is_read'] as int? ?? 0) == 1,
        createdAt: DateTime.parse(map['created_at'] as String),
        metadata: map['metadata'] != null
            ? _decodeMetadata(map['metadata'] as String)
            : null,
      );

  AppNotification copyWith({bool? isRead}) => AppNotification(
        id: id,
        type: type,
        title: title,
        message: message,
        isRead: isRead ?? this.isRead,
        createdAt: createdAt,
        metadata: metadata,
      );

  // Simple key=value encoding to avoid importing dart:convert in model
  static String _encodeMetadata(Map<String, dynamic> m) =>
      m.entries.map((e) => '${e.key}=${e.value}').join('|');

  static Map<String, dynamic> _decodeMetadata(String s) =>
      Map.fromEntries(s.split('|').map((e) {
        final parts = e.split('=');
        return MapEntry(parts[0], parts.length > 1 ? parts[1] : '');
      }));
}
