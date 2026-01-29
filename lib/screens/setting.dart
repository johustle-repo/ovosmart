import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: const [
          ListTile(title: Text('Device Binding'), subtitle: Text('tray_001')),
          ListTile(title: Text('About'), subtitle: Text('OvoSmart v0.1')),
        ],
      ),
    );
  }
}
