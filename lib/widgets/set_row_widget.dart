import 'package:flutter/material.dart';
import 'package:ironlog/models/workout_set.dart';
import 'package:ironlog/utils/app_theme.dart';
import 'package:ironlog/utils/unit_converter.dart';

class SetRowWidget extends StatefulWidget {
  final WorkoutSet set;
  final String unit;
  final ValueChanged<WorkoutSet> onUpdate;
  final VoidCallback onToggleComplete;
  final VoidCallback onDelete;

  const SetRowWidget({
    super.key,
    required this.set,
    required this.unit,
    required this.onUpdate,
    required this.onToggleComplete,
    required this.onDelete,
  });

  @override
  State<SetRowWidget> createState() => _SetRowWidgetState();
}

class _SetRowWidgetState extends State<SetRowWidget> {
  late TextEditingController _weightController;
  late TextEditingController _repsController;

  @override
  void initState() {
    super.initState();
    final displayWt = UnitConverter.displayWeight(
      widget.set.weightKg,
      widget.unit,
    );
    _weightController = TextEditingController(
      text: displayWt > 0
          ? (displayWt % 1 == 0
              ? displayWt.toStringAsFixed(0)
              : displayWt.toStringAsFixed(1))
          : '',
    );
    _repsController = TextEditingController(
      text: widget.set.reps > 0 ? widget.set.reps.toString() : '',
    );
  }

  @override
  void didUpdateWidget(SetRowWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.set.weightKg != widget.set.weightKg ||
        oldWidget.unit != widget.unit) {
      final displayWt = UnitConverter.displayWeight(
        widget.set.weightKg,
        widget.unit,
      );
      final newText = displayWt > 0
          ? (displayWt % 1 == 0
              ? displayWt.toStringAsFixed(0)
              : displayWt.toStringAsFixed(1))
          : '';
      if (_weightController.text != newText) {
        _weightController.text = newText;
      }
    }
    if (oldWidget.set.reps != widget.set.reps) {
      final newReps = widget.set.reps > 0 ? widget.set.reps.toString() : '';
      if (_repsController.text != newReps) {
        _repsController.text = newReps;
      }
    }
  }

  @override
  void dispose() {
    _weightController.dispose();
    _repsController.dispose();
    super.dispose();
  }

  void _onFieldsChanged() {
    final inputWt = double.tryParse(_weightController.text.trim()) ?? 0.0;
    final storedKg = UnitConverter.inputToKg(inputWt, widget.unit);
    final reps = int.tryParse(_repsController.text.trim()) ?? 0;

    widget.onUpdate(widget.set.copyWith(
      weightKg: storedKg,
      reps: reps,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isDone = widget.set.isCompleted;
    final secondary = AppTheme.secondaryTextColor(context);
    final elevated = AppTheme.elevatedSurfaceColor(context);
    final border = AppTheme.borderColor(context);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: isDone
            ? AppTheme.accentGreen.withValues(alpha: 0.10)
            : AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDone
              ? AppTheme.accentGreen.withValues(alpha: 0.45)
              : border,
          width: isDone ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          // Large set badge
          Container(
            width: 42,
            height: 50,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isDone
                  ? AppTheme.accentGreen.withValues(alpha: 0.2)
                  : elevated,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${widget.set.setOrder}',
              style: AppTheme.numeralStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: isDone ? AppTheme.accentGreen : secondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Large weight input
          Expanded(
            flex: 3,
            child: SizedBox(
              height: 50,
              child: TextField(
                controller: _weightController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                textAlign: TextAlign.center,
                style: AppTheme.numeralStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
                decoration: InputDecoration(
                  hintText: '0',
                  suffixText: widget.unit,
                  suffixStyle: TextStyle(
                    fontSize: 11,
                    color: secondary,
                    fontWeight: FontWeight.w600,
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                ),
                onChanged: (_) => _onFieldsChanged(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Large reps input
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 50,
              child: TextField(
                controller: _repsController,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                style: AppTheme.numeralStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
                decoration: InputDecoration(
                  hintText: '0',
                  suffixText: 'r',
                  suffixStyle: TextStyle(
                    fontSize: 11,
                    color: secondary,
                    fontWeight: FontWeight.w600,
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                ),
                onChanged: (_) => _onFieldsChanged(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Sweaty-hands 50x50 check-off button
          Material(
            color: isDone ? AppTheme.accentGreen : elevated,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: widget.onToggleComplete,
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDone ? AppTheme.accentGreen : border,
                  ),
                ),
                child: Icon(
                  Icons.check_rounded,
                  color: isDone ? AppTheme.onGreen : secondary,
                  size: 28,
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          // Delete button with accessible 48dp height
          SizedBox(
            width: 36,
            height: 50,
            child: IconButton(
              padding: EdgeInsets.zero,
              icon: const Icon(
                Icons.close_rounded,
                size: 18,
                color: AppTheme.accentRed,
              ),
              tooltip: 'Remove set',
              onPressed: widget.onDelete,
            ),
          ),
        ],
      ),
    );
  }
}
