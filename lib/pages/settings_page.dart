import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_settings_provider.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('Mode Gelap'),
            subtitle: const Text('Ubah tema aplikasi terang atau gelap'),
            value: settings.isDarkMode,
            onChanged: (val) {
              context.read<AppSettingsProvider>().toggleDarkMode(val);
            },
          ),
          SwitchListTile(
            title: const Text('Pengingat Harian'),
            subtitle: const Text('Aktifkan notifikasi pengingat kebiasaan'),
            value: settings.isReminderActive,
            onChanged: (val) {
              context.read<AppSettingsProvider>().toggleReminder(val);
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Keluar ke Halaman Login'),
            onTap: () {
              Navigator.pushNamedAndRemoveUntil(
                context,
                '/login',
                (route) => false,
              );
            },
          ),
        ],
      ),
    );
  }
}