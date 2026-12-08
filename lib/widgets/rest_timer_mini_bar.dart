import 'package:flutter/material.dart';
import 'package:ironlog/services/rest_timer_service.dart';
import 'package:ironlog/utils/app_theme.dart';
import 'package:ironlog/widgets/rest_timer_sheet.dart';

class RestTimerMiniBar extends StatelessWidget {
  final RestTimerService timerService;

  const RestTimerMiniBar({
    super.key,
    required this.timerService,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: timerService,
      builder: (context, _) {
        if (!timerService.isRunning) return const SizedBox.shrink();

        final state = timerService.state;
        final secondary = AppTheme.secondaryTextColor(context);

        return Material(
          elevation: 8,
          color: AppTheme.cardColor(context),
          child: InkWell(
            onTap: () {
              showModalBottomSheet(
                context: context,
                backgroundColor: AppTheme.cardColor(context),
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                builder: (_) => RestTimerSheet(timerService: timerService),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: AppTheme.accentGold, width: 2),
                ),
              ),
              child: Row(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: state.progress,
                        strokeWidth: 3,
                        backgroundColor:
                            AppTheme.accentGold.withValues(alpha: 0.2),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppTheme.accentGold,
                        ),
                      ),
                      const Icon(
                        Icons.timer_outlined,
                        size: 16,
                        color: AppTheme.accentGold,
                      ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'REST TIMER',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: secondary,
                        ),
                      ),
                      Text(
                        state.formattedRemaining,
                        style: AppTheme.numeralStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.accentGold,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  IconButton(
                    icon: Icon(
                      state.isPaused
                          ? Icons.play_arrow_rounded
                          : Icons.pause_rounded,
                      color: AppTheme.accentGold,
                    ),
                    onPressed: () {
                      if (state.isPaused) {
                        timerService.resume();
                      } else {
                        timerService.pause();
                      }
                    },
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: secondary),
                    onPressed: () => timerService.stop(),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
