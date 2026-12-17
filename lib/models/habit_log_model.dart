class HabitLogModel {
  final String id;
  final String habitId;
  final String logDate; // Format YYYY-MM-DD
  final bool isCompleted;
  final String quickNote;
  final bool isSynced;

  HabitLogModel({
    required this.id,
    required this.habitId,
    required this.logDate,
    required this.isCompleted,
    this.quickNote = '',
    this.isSynced = false,
  });

  factory HabitLogModel.fromMap(Map<String, dynamic> map) {
    return HabitLogModel(
      id: (map['id'] ?? '').toString(),
      habitId: (map['habitId'] ?? map['habit_id'] ?? '').toString(),
      logDate: (map['logDate'] ?? map['log_date'] ?? '').toString(),
      isCompleted: (map['isCompleted'] == true) ||
          (map['is_completed'] == 1) ||
          (map['is_completed'] == true),
      quickNote: (map['quickNote'] ?? map['quick_note'] ?? '').toString(),
      isSynced: (map['isSynced'] == true) ||
          (map['is_synced'] == 1) ||
          (map['is_synced'] == true),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'habitId': habitId,
      'logDate': logDate,
      'isCompleted': isCompleted,
      'quickNote': quickNote,
      'isSynced': isSynced,
    };
  }

  Map<String, dynamic> toSqliteMap() {
    return {
      'id': id,
      'habit_id': habitId,
      'log_date': logDate,
      'is_completed': isCompleted ? 1 : 0,
      'quick_note': quickNote,
      'is_synced': isSynced ? 1 : 0,
    };
  }

  HabitLogModel copyWith({
    String? id,
    String? habitId,
    String? logDate,
    bool? isCompleted,
    String? quickNote,
    bool? isSynced,
  }) {
    return HabitLogModel(
      id: id ?? this.id,
      habitId: habitId ?? this.habitId,
      logDate: logDate ?? this.logDate,
      isCompleted: isCompleted ?? this.isCompleted,
      quickNote: quickNote ?? this.quickNote,
      isSynced: isSynced ?? this.isSynced,
    );
  }
}