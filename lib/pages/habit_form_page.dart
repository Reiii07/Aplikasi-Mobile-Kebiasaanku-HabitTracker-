import 'package:flutter/material.dart';

import '../models/habit_model.dart';

class HabitFormPage extends StatefulWidget {
  const HabitFormPage({super.key});

  @override
  State<HabitFormPage> createState() => _HabitFormPageState();
}

class _HabitFormPageState extends State<HabitFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _targetController = TextEditingController(text: '5');
  final _durationController = TextEditingController(text: '20');
  final _reminderController = TextEditingController(text: '07:00');

  bool _initialized = false;
  HabitModel? _editingHabit;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is HabitModel) {
        _editingHabit = args;
        _titleController.text = args.title;
        _targetController.text = args.targetPerWeek.toString();
        _durationController.text = args.durationMinutes?.toString() ?? '';
        _reminderController.text = args.reminderTime;
      }
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _targetController.dispose();
    _durationController.dispose();
    _reminderController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final target = int.tryParse(_targetController.text.trim()) ?? 5;
    final duration = int.tryParse(_durationController.text.trim());
    final reminder = _reminderController.text.trim().isEmpty
        ? '07:00'
        : _reminderController.text.trim();

    final habit = HabitModel(
      id: _editingHabit?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      userId: _editingHabit?.userId ?? 'local-user',
      title: _titleController.text.trim(),
      targetPerWeek: target.clamp(1, 7),
      durationMinutes: duration,
      reminderTime: reminder,
    );

    Navigator.pop(context, habit);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = _editingHabit != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Kebiasaan' : 'Tambah Kebiasaan'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Nama Kebiasaan',
                  border: OutlineInputBorder(),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Nama kebiasaan wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _targetController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Target per Minggu (1–7 hari)',
                  border: OutlineInputBorder(),
                ),
                validator: (val) {
                  final n = int.tryParse((val ?? '').trim());
                  if (n == null || n < 1 || n > 7) {
                    return 'Masukkan angka 1 sampai 7';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _durationController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Target Durasi (menit, opsional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _reminderController,
                decoration: const InputDecoration(
                  labelText: 'Jam Pengingat (contoh: 07:00)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(onPressed: _save, child: const Text('Simpan')),
            ],
          ),
        ),
      ),
    );
  }
}
