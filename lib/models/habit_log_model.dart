/// Model data untuk catatan harian (check-in) sebuah kebiasaan.
class HabitLogModel {
  final String id;
  final String habitId;
  final String userId;
  final String logDate; // Format YYYY-MM-DD
  final bool isCompleted;
  final String quickNote;
  final bool isSynced;
  final String updatedAt;

  HabitLogModel({
    required this.id,
    required this.habitId,
    this.userId = 'local-user',
    required this.logDate,
    required this.isCompleted,
    this.quickNote = '',
    this.isSynced = false,
    String? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now().toIso8601String();

  factory HabitLogModel.fromMap(Map<String, dynamic> map) {
    return HabitLogModel(
      id: (map['id'] ?? '').toString(),
      habitId: (map['habitId'] ?? map['habit_id'] ?? '').toString(),
      userId: (map['userId'] ?? map['user_id'] ?? 'local-user').toString(),
      logDate: (map['logDate'] ?? map['log_date'] ?? '').toString(),
      isCompleted:
          (map['isCompleted'] == true) ||
          (map['is_completed'] == 1) ||
          (map['is_completed'] == true),
      quickNote: (map['quickNote'] ?? map['quick_note'] ?? '').toString(),
      isSynced:
          (map['isSynced'] == true) ||
          (map['is_synced'] == 1) ||
          (map['is_synced'] == true),
      updatedAt: (map['updatedAt'] ??
              map['updated_at'] ??
              DateTime.now().toIso8601String())
          .toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'habitId': habitId,
      'userId': userId,
      'logDate': logDate,
      'isCompleted': isCompleted,
      'quickNote': quickNote,
      'isSynced': isSynced,
      'updatedAt': updatedAt,
    };
  }

  Map<String, dynamic> toSqliteMap() {
    return {
      'id': id,
      'habit_id': habitId,
      'user_id': userId,
      'log_date': logDate,
      'is_completed': isCompleted ? 1 : 0,
      'quick_note': quickNote,
      'is_synced': isSynced ? 1 : 0,
      'updated_at': updatedAt,
    };
  }

  HabitLogModel copyWith({
    String? id,
    String? habitId,
    String? userId,
    String? logDate,
    bool? isCompleted,
    String? quickNote,
    bool? isSynced,
    String? updatedAt,
  }) {
    return HabitLogModel(
      id: id ?? this.id,
      habitId: habitId ?? this.habitId,
      userId: userId ?? this.userId,
      logDate: logDate ?? this.logDate,
      isCompleted: isCompleted ?? this.isCompleted,
      quickNote: quickNote ?? this.quickNote,
      isSynced: isSynced ?? this.isSynced,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
