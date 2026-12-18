import 'package:flutter_test/flutter_test.dart';
import 'package:kebiasaanku/models/habit_log_model.dart';
import 'package:kebiasaanku/models/habit_model.dart';
import 'package:kebiasaanku/models/quote_model.dart';

void main() {
  group('Models Unit Tests', () {
    test('HabitModel serializes toMap, toSqliteMap, and deserializes fromMap', () {
      final habit = HabitModel(
        id: 'h-1',
        userId: 'u-1',
        title: 'Belajar Mobile',
        category: 'Belajar',
        targetPerWeek: 5,
        durationMinutes: 45,
        reminderTime: '19:00',
        isSynced: true,
        updatedAt: '2026-12-18T08:00:00.000',
      );

      final map = habit.toMap();
      final fromCamel = HabitModel.fromMap(map);
      expect(fromCamel.id, 'h-1');
      expect(fromCamel.title, 'Belajar Mobile');
      expect(fromCamel.targetPerWeek, 5);
      expect(fromCamel.durationMinutes, 45);
      expect(fromCamel.isSynced, isTrue);

      final sqliteMap = habit.toSqliteMap();
      expect(sqliteMap['is_synced'], 1);
      expect(sqliteMap['is_deleted'], 0);

      final fromSnake = HabitModel.fromMap(sqliteMap);
      expect(fromSnake.userId, 'u-1');
      expect(fromSnake.reminderTime, '19:00');
      expect(fromSnake.isSynced, isTrue);
    });

    test('HabitLogModel handles sqlite boolean integers and copyWith', () {
      final log = HabitLogModel(
        id: 'log_h1_2026-12-18',
        habitId: 'h1',
        userId: 'u-1',
        logDate: '2026-12-18',
        isCompleted: true,
        quickNote: 'Selesai tepat waktu',
        isSynced: false,
      );

      final sqlite = log.toSqliteMap();
      expect(sqlite['is_completed'], 1);
      expect(sqlite['is_synced'], 0);

      final restored = HabitLogModel.fromMap(sqlite);
      expect(restored.isCompleted, isTrue);
      expect(restored.isSynced, isFalse);
      expect(restored.quickNote, 'Selesai tepat waktu');

      final synced = restored.copyWith(isSynced: true);
      expect(synced.isSynced, isTrue);
      expect(synced.id, log.id);
    });

    test('QuoteModel fromJson and toJson preserve fields', () {
      final quote = QuoteModel.fromJson({
        'id': 42,
        'quote': 'Tetap konsisten setiap hari.',
        'author': 'KebiasaanKu',
      });

      expect(quote.id, 42);
      expect(quote.quote, 'Tetap konsisten setiap hari.');
      expect(quote.author, 'KebiasaanKu');
      expect(quote.toJson(), {
        'id': 42,
        'quote': 'Tetap konsisten setiap hari.',
        'author': 'KebiasaanKu',
      });
    });
  });
}
