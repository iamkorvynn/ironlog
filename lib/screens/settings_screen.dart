import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:ironlog/services/database_service.dart';
import 'package:ironlog/services/settings_service.dart';
import 'package:ironlog/utils/app_theme.dart';
import 'package:ironlog/utils/constants.dart';
import 'package:ironlog/widgets/confirm_dialog.dart';
import 'package:ironlog/widgets/unit_toggle_switch.dart';

/// Form Bug Avoidance Rule: Uses SingleChildScrollView + Column (NEVER ListView for forms).
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SettingsService _settingsService = SettingsService();
  final DatabaseService _db = DatabaseService();

  @override
  void initState() {
    super.initState();
    _settingsService.addListener(_onSettingsUpdated);
  }

  @override
  void dispose() {
    _settingsService.removeListener(_onSettingsUpdated);
    super.dispose();
  }

  void _onSettingsUpdated() {
    if (mounted) setState(() {});
  }

  Future<void> _exportData() async {
    final export = await _db.exportData();
    final jsonStr = jsonEncode(export.toJson());
    if (mounted) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Export Data (JSON)'),
          content: SingleChildScrollView(
            child: SelectableText(
              jsonStr,
              style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _clearAllData() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => const ConfirmDialog(
        title: 'Clear All Data',
        content:
            'This will permanently remove all workouts, PRs, and custom exercises. Built-in exercises will be retained. Proceed?',
        confirmLabel: 'Clear All',
        isDestructive: true,
      ),
    );

    if (confirm == true && mounted) {
      await _db.clearAllData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All user data cleared.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = _settingsService.settings;
    final secondary = AppTheme.secondaryTextColor(context);
    final border = AppTheme.borderColor(context);
    final isDark = _settingsService.themeMode != 'light';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionLabel(label: 'Units & Measurements'),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.scale_outlined, color: secondary, size: 22),
                        const SizedBox(width: 12),
                        const Text(
                          'Weight Unit',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    UnitToggleSwitch(
                      currentUnit: settings.weightUnit,
                      onChanged: (u) => _settingsService.setWeightUnit(u),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 22),
            _SectionLabel(label: 'Rest Timer Defaults'),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.timer_outlined,
                                color: secondary, size: 22),
                            const SizedBox(width: 12),
                            const Text(
                              'Default Rest Duration',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppTheme.isDark(context)
                                ? const Color(0xFF0C0E12)
                                : AppTheme.lightSurfaceElevated,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: border),
                          ),
                          child: Row(
                            children: AppConstants.defaultRestPresets.map((sec) {
                              final selected =
                                  settings.defaultRestDurationSeconds == sec;
                              return Expanded(
                                child: GestureDetector(
                                  onTap: () => _settingsService
                                      .setDefaultRestSeconds(sec),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 150),
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 9),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? AppTheme.accentGold
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                    child: Text(
                                      '${sec}s',
                                      style: AppTheme.numeralStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: selected
                                            ? AppTheme.onGold
                                            : secondary,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  SwitchListTile(
                    secondary:
                        Icon(Icons.vibration_rounded, color: secondary, size: 22),
                    title: const Text(
                      'Vibrate when Rest Ends',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Haptic alert at 00:00',
                      style: TextStyle(fontSize: 12, color: secondary),
                    ),
                    value: settings.vibrateOnRestEnd,
                    onChanged: (val) => _settingsService.toggleVibration(val),
                  ),
                  const Divider(),
                  SwitchListTile(
                    secondary: Icon(Icons.notifications_active_outlined,
                        color: secondary, size: 22),
                    title: const Text(
                      'Notification Sound',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Play chime when rest timer finishes',
                      style: TextStyle(fontSize: 12, color: secondary),
                    ),
                    value: settings.soundOnRestEnd,
                    onChanged: (val) => _settingsService.toggleSound(val),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),
            _SectionLabel(label: 'Appearance'),
            const SizedBox(height: 8),
            Card(
              child: SwitchListTile(
                secondary:
                    Icon(Icons.dark_mode_outlined, color: secondary, size: 22),
                title: const Text(
                  'Dark Mode',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'High-contrast gym-ready theme',
                  style: TextStyle(fontSize: 12, color: secondary),
                ),
                value: isDark,
                onChanged: (val) =>
                    _settingsService.setThemeMode(val ? 'dark' : 'light'),
              ),
            ),

            const SizedBox(height: 22),
            _SectionLabel(label: 'Data Management'),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.download_rounded, color: secondary),
                    title: const Text(
                      'Export Backup (JSON)',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Download complete workout history',
                      style: TextStyle(fontSize: 12, color: secondary),
                    ),
                    trailing: Icon(Icons.chevron_right_rounded, color: secondary),
                    onTap: _exportData,
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(
                      Icons.delete_forever_rounded,
                      color: AppTheme.accentRed,
                    ),
                    title: const Text(
                      'Clear All Data',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.accentRed,
                      ),
                    ),
                    subtitle: Text(
                      'Permanently delete logs and PRs',
                      style: TextStyle(fontSize: 12, color: secondary),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: AppTheme.accentRed,
                    ),
                    onTap: _clearAllData,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),
            Center(
              child: Column(
                children: [
                  Text(
                    '${AppConstants.appName} v1.1.0',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: secondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Local-only gym tracker • Built for peak performance',
                    style: TextStyle(fontSize: 12, color: secondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;

  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
          color: AppTheme.secondaryTextColor(context),
        ),
      ),
    );
  }
}
