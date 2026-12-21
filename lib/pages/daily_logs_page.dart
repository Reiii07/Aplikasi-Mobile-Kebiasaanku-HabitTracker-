import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/habit_model.dart';
import '../state/habit_provider.dart';

/// Halaman Catatan Harian untuk mencatat dan melihat status setiap kebiasaan
/// (Selesai atau Belum selesai) berdasarkan tanggal yang dipilih.
class DailyLogsPage extends StatefulWidget {
  final DateTime? initialDate;

  const DailyLogsPage({super.key, this.initialDate});

  @override
  State<DailyLogsPage> createState() => _DailyLogsPageState();
}

class _DailyLogsPageState extends State<DailyLogsPage> {
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final base = widget.initialDate ?? DateTime.now();
    _selectedDate = DateTime(base.year, base.month, base.day);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedDate = DateTime(picked.year, picked.month, picked.day);
    });
  }

  void _shiftDate(int deltaDays) {
    setState(() {
      _selectedDate = _selectedDate.add(Duration(days: deltaDays));
    });
  }

  Future<void> _openEditNoteDialog(
    HabitModel habit,
    bool currentCompleted,
    String currentNote,
  ) async {
    final noteController = TextEditingController(text: currentNote);
    bool isCompleted = currentCompleted;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(habit.title),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tanggal: ${HabitProvider.formatDate(_selectedDate)}',
                    style: Theme.of(dialogContext).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(isCompleted ? 'Selesai' : 'Belum selesai'),
                    subtitle: const Text('Status catatan harian'),
                    value: isCompleted,
                    onChanged: (val) => setDialogState(() => isCompleted = val),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: noteController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Catatan harian (opsional)',
                      hintText: 'Contoh: Selesai 30 menit / tertunda karena tugas',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    final noteText = noteController.text.trim();
    WidgetsBinding.instance.addPostFrameCallback((_) => noteController.dispose());

    if (saved != true || !mounted) return;
    await context.read<HabitProvider>().toggleHabitCompletion(
      habit,
      isCompleted: isCompleted,
      quickNote: noteText,
      date: _selectedDate,
    );
  }

  @override
  Widget build(BuildContext context) {
    const brandOrange = Color(0xFFFC4C02);
    final theme = Theme.of(context);
    final dateStr = HabitProvider.formatDate(_selectedDate);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catatan Harian'),
        actions: [
          IconButton(
            tooltip: 'Pilih Tanggal',
            icon: const Icon(Icons.calendar_month_outlined),
            onPressed: _pickDate,
          ),
        ],
      ),
      body: Consumer<HabitProvider>(
        builder: (context, habitProvider, _) {
          final habits = habitProvider.habits;
          var doneCount = 0;
          for (final h in habits) {
            if (habitProvider.getLogForDate(h.id, _selectedDate)?.isCompleted ==
                true) {
              doneCount++;
            }
          }
          final notDoneCount = habits.length - doneCount;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'Hari Sebelumnya',
                            onPressed: () => _shiftDate(-1),
                            icon: const Icon(Icons.chevron_left),
                          ),
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: _pickDate,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      'Tanggal Catatan',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      dateStr,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: brandOrange,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Hari Berikutnya',
                            onPressed: () => _shiftDate(1),
                            icon: const Icon(Icons.chevron_right),
                          ),
                        ],
                      ),
                      const Divider(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Text(
                            '$doneCount Selesai',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: Colors.green,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '$notDoneCount Belum selesai',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (habits.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Belum ada kebiasaan terdaftar untuk dicatat.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                ...habits.map((habit) {
                  final log = habitProvider.getLogForDate(
                    habit.id,
                    _selectedDate,
                  );
                  final isCompleted = log?.isCompleted == true;
                  final note = log?.quickNote ?? '';

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      onTap: () =>
                          _openEditNoteDialog(habit, isCompleted, note),
                      leading: Checkbox(
                        activeColor: Colors.green,
                        value: isCompleted,
                        onChanged: (val) async {
                          await context
                              .read<HabitProvider>()
                              .toggleHabitCompletion(
                                habit,
                                isCompleted: val ?? false,
                                date: _selectedDate,
                              );
                        },
                      ),
                      title: Text(
                        habit.title,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 2),
                          Text(
                            isCompleted ? 'Status: Selesai' : 'Status: Belum selesai',
                            style: TextStyle(
                              color: isCompleted
                                  ? Colors.green
                                  : theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                          if (note.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Catatan: $note',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ],
                      ),
                      trailing: IconButton(
                        tooltip: 'Ubah Catatan Harian',
                        icon: const Icon(Icons.edit_note_outlined),
                        onPressed: () =>
                            _openEditNoteDialog(habit, isCompleted, note),
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}
