import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/habit_model.dart';
import '../state/app_settings_provider.dart';
import '../state/auth_provider.dart';
import '../state/habit_provider.dart';

class HabitFormPage extends StatefulWidget {
  final HabitModel? initialHabit;

  const HabitFormPage({super.key, this.initialHabit});

  @override
  State<HabitFormPage> createState() => _HabitFormPageState();
}

class _HabitFormPageState extends State<HabitFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _minutesController = TextEditingController(text: '30');

  final List<String> _categories = const [
    'Belajar',
    'Olahraga',
    'Tidur Teratur',
    'Aktivitas Harian',
  ];

  String _selectedCategory = 'Belajar';
  int _targetPerWeek = 5;
  String _reminderTime = '07:00';
  HabitModel? _editingHabit;
  bool _initialized = false;
  bool _isSaving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final routeArg = ModalRoute.of(context)?.settings.arguments;
    final habit = widget.initialHabit ?? (routeArg is HabitModel ? routeArg : null);
    if (habit != null) {
      _editingHabit = habit;
      _titleController.text = habit.title;
      _minutesController.text = (habit.durationMinutes ?? 30).toString();
      _selectedCategory = _categories.contains(habit.category)
          ? habit.category
          : _categories.last;
      _targetPerWeek = habit.targetPerWeek.clamp(1, 7);
      _reminderTime = habit.reminderTime;
    } else {
      _reminderTime = context.read<AppSettingsProvider>().defaultReminderTime;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _minutesController.dispose();
    super.dispose();
  }

  Future<void> _pickReminderTime() async {
    final parts = _reminderTime.split(':');
    final initialHour = int.tryParse(parts.first) ?? 7;
    final initialMinute = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;

    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initialHour, minute: initialMinute),
    );
    if (picked == null || !mounted) return;

    final hh = picked.hour.toString().padLeft(2, '0');
    final mm = picked.minute.toString().padLeft(2, '0');
    setState(() => _reminderTime = '$hh:$mm');
  }

  Future<void> _saveHabit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSaving = true);

    final auth = context.read<AuthProvider>();
    final habitProvider = context.read<HabitProvider>();
    final title = _titleController.text.trim();
    final minutes = int.tryParse(_minutesController.text.trim()) ?? 30;
    final userId = _editingHabit?.userId ?? auth.userId ?? 'local-user';

    final habit = HabitModel(
      id: _editingHabit?.id ?? 'habit_${DateTime.now().microsecondsSinceEpoch}',
      userId: userId,
      title: title,
      category: _selectedCategory,
      targetPerWeek: _targetPerWeek,
      durationMinutes: minutes,
      reminderTime: _reminderTime,
      isSynced: false,
    );

    await habitProvider.addOrUpdateHabit(habit);

    if (!mounted) return;
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _editingHabit == null
              ? 'Kebiasaan "$title" berhasil ditambahkan!'
              : 'Kebiasaan "$title" diperbarui!',
        ),
      ),
    );
    Navigator.pop(context, habit);
  }

  Future<void> _deleteHabit() async {
    final editing = _editingHabit;
    if (editing == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Kebiasaan?'),
        content: Text(
          'Kebiasaan "${editing.title}" beserta riwayatnya akan dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;
    await context.read<HabitProvider>().deleteHabit(editing.id);
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isEditMode = _editingHabit != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditMode ? 'Edit Kebiasaan' : 'Kebiasaan Baru'),
        actions: [
          if (isEditMode)
            IconButton(
              onPressed: _isSaving ? null : _deleteHabit,
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Hapus Kebiasaan',
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _titleController,
                    decoration: InputDecoration(
                      labelText: 'Nama Kebiasaan',
                      hintText: 'Contoh: Membaca Buku, Jogging,',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      prefixIcon: const Icon(Icons.flag_outlined),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Nama kebiasaan wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedCategory,
                    decoration: InputDecoration(
                      labelText: 'Kategori',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      prefixIcon: const Icon(Icons.category_outlined),
                    ),
                    items: _categories
                        .map(
                          (cat) => DropdownMenuItem(value: cat, child: Text(cat)),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedCategory = val);
                      }
                    },
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Target Per Minggu',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            Text(
                              '$_targetPerWeek hari / minggu',
                              style: const TextStyle(
                                color: Color(0xFFFC4C02),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: _targetPerWeek.toDouble(),
                          min: 1,
                          max: 7,
                          divisions: 6,
                          label: '$_targetPerWeek hari',
                          onChanged: (val) {
                            setState(() => _targetPerWeek = val.round());
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _minutesController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Target Durasi (Menit)',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      prefixIcon: const Icon(Icons.timer_outlined),
                    ),
                    validator: (val) {
                      final parsed = int.tryParse((val ?? '').trim());
                      if (parsed == null || parsed <= 0) {
                        return 'Masukkan durasi minimal 1 menit';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                    leading: const Icon(Icons.alarm),
                    title: const Text('Jam Pengingat'),
                    subtitle: Text('Pengingat harian pada pukul $_reminderTime'),
                    trailing: const Icon(Icons.edit_calendar_outlined),
                    onTap: _pickReminderTime,
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    height: 48,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFFC4C02),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _isSaving ? null : _saveHabit,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(
                        isEditMode ? 'Perbarui Kebiasaan' : 'Simpan Kebiasaan',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
