import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/app_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appProvider = context.watch<AppProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          // Profile section
          Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Icon(
                      Icons.phone_android,
                      size: 30,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appProvider.deviceName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'ID: ${appProvider.deviceId.substring(0, 8)}...',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () => _editDeviceName(context, appProvider),
                  ),
                ],
              ),
            ),
          ),

          // Appearance section
          _SectionHeader(title: 'Appearance'),

          // Theme mode
          ListTile(
            leading: const Icon(Icons.brightness_6),
            title: const Text('Theme'),
            subtitle: Text(_themeModeLabel(appProvider.themeMode)),
            onTap: () => _showThemePicker(context, appProvider),
          ),

          // Accent color
          ListTile(
            leading: const Icon(Icons.palette),
            title: const Text('Accent Color'),
            trailing: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: appProvider.accentColor,
                shape: BoxShape.circle,
                border: Border.all(color: theme.colorScheme.outline),
              ),
            ),
            onTap: () => _showColorPicker(context, appProvider),
          ),

          const Divider(),

          // Network section
          _SectionHeader(title: 'Network'),

          const ListTile(
            leading: Icon(Icons.wifi),
            title: Text('Wi-Fi Direct'),
            subtitle: Text('Automatic peer discovery'),
            trailing: Switch(value: true, onChanged: null),
          ),

          const ListTile(
            leading: Icon(Icons.qr_code),
            title: Text('QR Code Pairing'),
            subtitle: Text('Scan or show QR code to connect'),
          ),

          const Divider(),

          // Security section
          _SectionHeader(title: 'Security'),

          const ListTile(
            leading: Icon(Icons.lock),
            title: Text('End-to-End Encryption'),
            subtitle: Text('AES-256 for files, TLS for messages'),
            trailing: Icon(Icons.check_circle, color: Colors.green),
          ),

          const ListTile(
            leading: Icon(Icons.key),
            title: Text('Encryption Keys'),
            subtitle: Text('Manage session keys'),
          ),

          const Divider(),

          // Storage section
          _SectionHeader(title: 'Storage'),

          const ListTile(
            leading: Icon(Icons.folder),
            title: Text('Download Location'),
            subtitle: Text('Internal Storage / NearbyShare'),
          ),

          ListTile(
            leading: const Icon(Icons.auto_awesome),
            title: const Text('Auto-Sort Files'),
            subtitle: const Text('Organize files by type automatically'),
            trailing: Switch(
              value: true,
              onChanged: (value) {
                // Toggle auto-sort
              },
            ),
          ),

          const Divider(),

          // About section
          _SectionHeader(title: 'About'),

          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('NearbyShare'),
            subtitle: Text('Version 1.0.0'),
          ),

          ListTile(
            leading: const Icon(Icons.code),
            title: const Text('Open Source Licenses'),
            onTap: () {
              showLicensePage(
                context: context,
                applicationName: 'NearbyShare',
                applicationVersion: '1.0.0',
              );
            },
          ),
        ],
      ),
    );
  }

  String _themeModeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system:
        return 'System default';
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
    }
  }

  void _editDeviceName(BuildContext context, AppProvider provider) {
    final controller = TextEditingController(text: provider.deviceName);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Device Name'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Enter device name',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final name = controller.text.trim();
              if (name.isNotEmpty) {
                provider.setDeviceName(name);
              }
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showThemePicker(BuildContext context, AppProvider provider) {
    showDialog(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Choose Theme'),
        children: [
          ListTile(
            leading: Icon(
              Icons.brightness_auto,
              color: provider.themeMode == ThemeMode.system ? Theme.of(context).colorScheme.primary : null,
            ),
            title: const Text('System default'),
            selected: provider.themeMode == ThemeMode.system,
            onTap: () {
              provider.setThemeMode(ThemeMode.system);
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: Icon(
              Icons.light_mode,
              color: provider.themeMode == ThemeMode.light ? Theme.of(context).colorScheme.primary : null,
            ),
            title: const Text('Light'),
            selected: provider.themeMode == ThemeMode.light,
            onTap: () {
              provider.setThemeMode(ThemeMode.light);
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: Icon(
              Icons.dark_mode,
              color: provider.themeMode == ThemeMode.dark ? Theme.of(context).colorScheme.primary : null,
            ),
            title: const Text('Dark'),
            selected: provider.themeMode == ThemeMode.dark,
            onTap: () {
              provider.setThemeMode(ThemeMode.dark);
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  void _showColorPicker(BuildContext context, AppProvider provider) {
    showDialog(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Choose Accent Color'),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: AppTheme.accentColors.map((color) {
                final isSelected = color.toARGB32() == provider.accentColor.toARGB32();
                return GestureDetector(
                  onTap: () {
                    provider.setAccentColor(color);
                    Navigator.pop(context);
                  },
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: isSelected
                          ? Border.all(color: Colors.white, width: 3)
                          : null,
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: color.withValues(alpha: 0.5),
                                blurRadius: 8,
                              )
                            ]
                          : null,
                    ),
                    child: isSelected
                        ? const Icon(Icons.check, color: Colors.white)
                        : null,
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
