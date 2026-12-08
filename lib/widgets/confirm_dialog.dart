import 'package:flutter/material.dart';
import 'package:ironlog/utils/app_theme.dart';

class ConfirmDialog extends StatelessWidget {
  final String title;
  final String content;
  final String confirmLabel;
  final bool isDestructive;

  const ConfirmDialog({
    super.key,
    required this.title,
    required this.content,
    this.confirmLabel = 'Confirm',
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        title,
        style: AppTheme.headlineStyle(fontSize: 22, fontWeight: FontWeight.w800),
      ),
      content: Text(
        content,
        style: TextStyle(
          fontSize: 14,
          color: AppTheme.secondaryTextColor(context),
          height: 1.4,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: isDestructive
              ? ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accentRed,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 44),
                )
              : ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 44),
                ),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    );
  }
}
