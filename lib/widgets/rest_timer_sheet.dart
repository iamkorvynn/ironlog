import 'package:flutter/material.dart';
import 'package:ironlog/services/rest_timer_service.dart';
import 'package:ironlog/utils/app_theme.dart';
import 'package:ironlog/utils/constants.dart';

class RestTimerSheet extends StatelessWidget {
  final RestTimerService timerService;

  const RestTimerSheet({
    super.key,
    required this.timerService,
  });

  @override
  Widget build(BuildContext context) {
    final secondary = AppTheme.secondaryTextColor(context);
    final border = AppTheme.borderColor(context);
    final elevated = AppTheme.elevatedSurfaceColor(context);

    return AnimatedBuilder(
      animation: timerService,
      builder: (context, _) {
        final state = timerService.state;

        return SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Rest Timer',
                  style: AppTheme.headlineStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: 170,
                  height: 170,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 160,
                        height: 160,
                        child: CircularProgressIndicator(
                          value: state.isRunning ? state.progress : 1.0,
                          strokeWidth: 8,
                          backgroundColor:
                              AppTheme.accentGold.withValues(alpha: 0.16),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppTheme.accentGold,
                          ),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            state.isRunning
                                ? state.formattedRemaining
                                : '00:00',
                            style: AppTheme.numeralStyle(
                              fontSize: 42,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                          Text(
                            state.isPaused
                                ? 'PAUSED'
                                : (state.isRunning ? 'RESTING' : 'READY'),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.accentGold,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton(
                      onPressed: () => timerService.addSeconds(-15),
                      child: const Text('-15s'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: () {
                        if (state.isPaused) {
                          timerService.resume();
                        } else if (state.isRunning) {
                          timerService.pause();
                        } else {
                          timerService.start(60);
                        }
                      },
                      child: Text(
                        state.isPaused
                            ? 'Resume'
                            : (state.isRunning ? 'Pause' : 'Start 60s'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton(
                      onPressed: () => timerService.addSeconds(15),
                      child: const Text('+15s'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'PRESETS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: secondary,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: AppConstants.defaultRestPresets.map((sec) {
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => timerService.start(sec),
                          child: Container(
                            height: 46,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: elevated,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: border),
                            ),
                            child: Text(
                              '${sec}s',
                              style: AppTheme.numeralStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
