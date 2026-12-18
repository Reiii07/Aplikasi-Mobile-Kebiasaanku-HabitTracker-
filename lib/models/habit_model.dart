/// Model data untuk entitas Kebiasaan (Habit) pada SQLite dan Cloud Firestore.
class HabitModel {
  final String id;
  final String userId;
  final String title;
  final String category;
  final int targetPerWeek;
  final int? durationMinutes;
  final String reminderTime;
  final bool isSynced;
  final String updatedAt;
  final bool isDeleted;

  HabitModel({
    required this.id,
    required this.userId,
    required this.title,
    this.category = 'Aktivitas Harian',
    required this.targetPerWeek,
    this.durationMinutes,
    required this.reminderTime,
    this.isSynced = false,
    String? updatedAt,
    this.isDeleted = false,
  }) : updatedAt = updatedAt ?? DateTime.now().toIso8601String();

  factory HabitModel.fromMap(Map<String, dynamic> map) {
    final rawTarget = map['targetPerWeek'] ?? map['target_per_week'] ?? 5;
    final rawDuration = map['durationMinutes'] ?? map['duration_minutes'];

    return HabitModel(
      id: (map['id'] ?? '').toString(),
      userId: (map['userId'] ?? map['user_id'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      category: (map['category'] ?? 'Aktivitas Harian').toString(),
      targetPerWeek: rawTarget is int
          ? rawTarget
          : (int.tryParse(rawTarget.toString()) ?? 5),
      durationMinutes: rawDuration is int
          ? rawDuration
          : (rawDuration != null ? int.tryParse(rawDuration.toString()) : null),
      reminderTime: (map['reminderTime'] ?? map['reminder_time'] ?? '07:00')
          .toString(),
      isSynced:
          (map['isSynced'] == true) ||
          (map['is_synced'] == 1) ||
          (map['is_synced'] == true),
      updatedAt: (map['updatedAt'] ??
              map['updated_at'] ??
              DateTime.now().toIso8601String())
          .toString(),
      isDeleted:
          (map['isDeleted'] == true) ||
          (map['is_deleted'] == 1) ||
          (map['is_deleted'] == true),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'category': category,
      'targetPerWeek': targetPerWeek,
      'durationMinutes': durationMinutes,
      'reminderTime': reminderTime,
      'isSynced': isSynced,
      'updatedAt': updatedAt,
      'isDeleted': isDeleted,
    };
  }

  Map<String, dynamic> toSqliteMap() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'category': category,
      'target_per_week': targetPerWeek,
      'duration_minutes': durationMinutes,
      'reminder_time': reminderTime,
      'is_synced': isSynced ? 1 : 0,
      'updated_at': updatedAt,
      'is_deleted': isDeleted ? 1 : 0,
    };
  }

  HabitModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? category,
    int? targetPerWeek,
    int? durationMinutes,
    String? reminderTime,
    bool? isSynced,
    String? updatedAt,
    bool? isDeleted,
  }) {
    return HabitModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      category: category ?? this.category,
      targetPerWeek: targetPerWeek ?? this.targetPerWeek,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      reminderTime: reminderTime ?? this.reminderTime,
      isSynced: isSynced ?? this.isSynced,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }
}
