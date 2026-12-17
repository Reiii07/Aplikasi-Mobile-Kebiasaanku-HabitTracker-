class HabitModel {
  final String id;
  final String userId;
  final String title;
  final int targetPerWeek;
  final int? durationMinutes;
  final String reminderTime;
  final bool isSynced;

  HabitModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.targetPerWeek,
    this.durationMinutes,
    required this.reminderTime,
    this.isSynced = false,
  });

  factory HabitModel.fromMap(Map<String, dynamic> map) {
    return HabitModel(
      id: (map['id'] ?? '').toString(),
      userId: (map['userId'] ?? map['user_id'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      targetPerWeek:
          (map['targetPerWeek'] ?? map['target_per_week'] ?? 5) as int,
      durationMinutes:
          map['durationMinutes'] as int? ?? map['duration_minutes'] as int?,
      reminderTime: (map['reminderTime'] ?? map['reminder_time'] ?? '07:00')
          .toString(),
      isSynced:
          (map['isSynced'] == true) ||
          (map['is_synced'] == 1) ||
          (map['is_synced'] == true),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'targetPerWeek': targetPerWeek,
      'durationMinutes': durationMinutes,
      'reminderTime': reminderTime,
      'isSynced': isSynced,
    };
  }

  Map<String, dynamic> toSqliteMap() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'target_per_week': targetPerWeek,
      'duration_minutes': durationMinutes,
      'reminder_time': reminderTime,
      'is_synced': isSynced ? 1 : 0,
    };
  }

  HabitModel copyWith({
    String? id,
    String? userId,
    String? title,
    int? targetPerWeek,
    int? durationMinutes,
    String? reminderTime,
    bool? isSynced,
  }) {
    return HabitModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      targetPerWeek: targetPerWeek ?? this.targetPerWeek,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      reminderTime: reminderTime ?? this.reminderTime,
      isSynced: isSynced ?? this.isSynced,
    );
  }
}
