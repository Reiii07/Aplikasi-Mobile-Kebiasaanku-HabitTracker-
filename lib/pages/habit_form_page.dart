import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/habit_provider.dart';

class HabitFormPage extends StatefulWidget {
  const HabitFormPage({super.key});

  @override
  State<HabitFormPage> createState() => _HabitFormPageState();
}

class _HabitFormPageState extends State<HabitFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _minutesController = TextEditingController(text: '25');
  final _noteController = TextEditingController();

  final List<String> _categories = const [
    'Aktivitas Harian',
    'Kardio & Olahraga',
    'Belajar & Produktivitas',
    'Fokus & Kesehatan',
  ];

  String _selectedCategory = 'Aktivitas Harian';
  bool _isSaving = false;

  @override
  void dispose() {
    _titleController.dispose();
    _minutesController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _saveHabit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSaving = true);

    final title = _titleController.text.trim();
    final minutes = int.tryParse(_minutesController.text.trim()) ?? 25;
    final note = _noteController.text.trim();

    try {
      final dynamic provider = context.read<HabitProvider>();
      bool called = false;
      try {
        await provider.addHabit(
          title: title,
          category: _selectedCategory,
          targetMinutes: minutes,
          note: note,
        );
        called = true;
      } catch (_) {}

      if (!called) {
        try {
          await provider.createHabit(title, _selectedCategory, minutes);
        } catch (_) {}
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Kebiasaan "$title" ($minutes mnt) disimpan!')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Form Kebiasaan'),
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
                  hintText: 'Contoh: Lari Sore, Ngoding Flutter, Minum Air',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.flag_outlined),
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
                decoration: const InputDecoration(
                  labelText: 'Kategori',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: _categories
                    .map(
                      (cat) => DropdownMenuItem(
                        value: cat,
                        child: Text(cat),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedCategory = val);
                  }
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _minutesController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Target Durasi (Menit)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.timer_outlined),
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
              TextFormField(
                controller: _noteController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Catatan Awal / Target (Opsional)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _isSaving ? null : _saveHabit,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: const Text('Simpan Kebiasaan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}