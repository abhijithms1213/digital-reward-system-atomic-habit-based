import 'package:flutter/material.dart';
import 'package:drewardsystem/screens/settings/viewmodel/settings_controller.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, this.controller = const SettingsController()});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About'),
            subtitle: const Text('Learn more about drewardsystem'),
            trailing: const Icon(Icons.chevron_right),
            onTap: controller.openAbout,
          ),
        ],
      ),
    );
  }
}
