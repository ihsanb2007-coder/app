import 'package:material_ui/material_ui.dart';

import '../../core/models/wellbeing_models.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';

class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key, required this.state});

  final AppState state;

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> {
  FocusTimerType _selectedType = FocusTimerType.pomodoro;
  int _customMinutes = 25;
  bool _strictMode = false;
  final _notesController = TextEditingController();

  static const _soundOptions = [
    'Silent',
    'Rain (Lo-Fi)',
    'Brown Noise',
    'Forest Stream',
    'Binaural Alpha',
  ];

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  String _formatSeconds(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Future<void> _confirmStrictExit(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const _StrictExitDialog(),
    );
    if (confirmed == true) {
      await widget.state.abortActiveSession();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = widget.state.activeSession;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                if (active == null) ...[
                  SegmentedButton<FocusTimerType>(
                    segments: FocusTimerType.values
                        .take(4)
                        .map(
                          (t) => ButtonSegment(
                            value: t,
                            label: Text(
                              t.label,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    selected: {_selectedType},
                    onSelectionChanged: (set) {
                      setState(() {
                        _selectedType = set.first;
                        if (_selectedType.defaultMinutes > 0) {
                          _customMinutes = _selectedType.defaultMinutes;
                        }
                      });
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    _selectedType == FocusTimerType.stopwatch
                        ? '00:00'
                        : '${_customMinutes.toString().padLeft(2, '0')}:00',
                    style: theme.textTheme.displayLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (_selectedType != FocusTimerType.stopwatch) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Slider(
                      value: _customMinutes.toDouble(),
                      min: 5,
                      max: 120,
                      divisions: 23,
                      label: '$_customMinutes min',
                      onChanged: (v) =>
                          setState(() => _customMinutes = v.round()),
                    ),
                  ],
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Strict Mode'),
                    subtitle: const Text(
                      'Locks session with delayed exit; emergency calls stay accessible',
                    ),
                    value: _strictMode,
                    onChanged: (v) => setState(() => _strictMode = v),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: widget.state.focusSound,
                    decoration: const InputDecoration(
                      labelText: 'Focus Soundscape',
                    ),
                    items: _soundOptions
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) widget.state.setFocusSound(v);
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _notesController,
                    decoration: const InputDecoration(
                      labelText: 'Session Intention / Note (optional)',
                      hintText: 'e.g., Finish Chapter 4 algorithms',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => widget.state.startFocusSession(
                        timerType: _selectedType,
                        durationMinutes: _customMinutes,
                        strictMode: _strictMode,
                        notes: _notesController.text,
                      ),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Start Focus Session'),
                    ),
                  ),
                ] else ...[
                  Chip(
                    avatar: Icon(
                      active.strictMode ? Icons.lock : Icons.timer_outlined,
                      size: 16,
                    ),
                    label: Text(
                      '${active.timerType.label}${active.strictMode ? ' • Strict Mode' : ''}',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    _formatSeconds(widget.state.remainingSeconds),
                    style: theme.textTheme.displayLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.primary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (active.notes != null && active.notes!.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      active.notes!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.slate500,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FilledButton.icon(
                        onPressed: () => widget.state.completeActiveSession(),
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('Complete'),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      OutlinedButton.icon(
                        onPressed: () => active.strictMode
                            ? _confirmStrictExit(context)
                            : widget.state.abortActiveSession(),
                        icon: const Icon(Icons.stop_circle_outlined),
                        label: Text(
                          active.strictMode ? 'Strict Exit' : 'End Early',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton.icon(
                    onPressed: () => widget.state.abortActiveSession(
                      emergencyOverride: true,
                    ),
                    icon: const Icon(
                      Icons.emergency_outlined,
                      color: AppColors.rose,
                    ),
                    label: const Text(
                      'Emergency Override',
                      style: TextStyle(color: AppColors.rose),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Multiplayer Focus Rooms
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Multiplayer Focus Rooms',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Study alongside accountability partners. Private device usage is never shared.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.slate500,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ...widget.state.focusRooms.map(
                  (room) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(child: Icon(Icons.groups)),
                    title: Text(
                      room.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${room.topic} • ${room.activeMembers} focusing • Code: ${room.inviteCode}',
                    ),
                    trailing: OutlinedButton(
                      onPressed: () =>
                          widget.state.toggleRoomMembership(room.id),
                      child: Text(room.joined ? 'Leave' : 'Join'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Session History
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Recent Sessions',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (widget.state.sessionHistory.isEmpty)
                  const Text('No sessions logged yet. Start your first block!')
                else
                  ...widget.state.sessionHistory
                      .take(8)
                      .map(
                        (s) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            s.status == SessionStatus.aborted
                                ? Icons.cancel_outlined
                                : Icons.check_circle_outline,
                            color: s.status == SessionStatus.aborted
                                ? AppColors.rose
                                : AppColors.emerald,
                          ),
                          title: Text(
                            '${s.timerType.label} • ${(s.actualDurationSeconds / 60).round()} min',
                          ),
                          subtitle: Text(
                            'Status: ${s.status.name} • +${s.xpAwarded} XP',
                          ),
                        ),
                      ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StrictExitDialog extends StatefulWidget {
  const _StrictExitDialog();

  @override
  State<_StrictExitDialog> createState() => _StrictExitDialogState();
}

class _StrictExitDialogState extends State<_StrictExitDialog> {
  int _secondsLeft = 15;

  @override
  void initState() {
    super.initState();
    _tick();
  }

  Future<void> _tick() async {
    while (mounted && _secondsLeft > 0) {
      await Future<void>.delayed(const Duration(seconds: 1));
      if (mounted) {
        setState(() => _secondsLeft--);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Strict Mode Delayed Exit'),
      content: Text(
        _secondsLeft > 0
            ? 'Strict Mode is active. Please pause and breathe for $_secondsLeft seconds before exiting early. Emergency calling and accessibility tools always remain available.'
            : 'Delayed exit unlocked. Exiting early will log an aborted session and forfeit your strict bonus.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Keep Focusing'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.rose),
          onPressed: _secondsLeft == 0
              ? () => Navigator.pop(context, true)
              : null,
          child: Text(
            _secondsLeft > 0 ? 'Wait ($_secondsLeft s)' : 'Confirm Exit',
          ),
        ),
      ],
    );
  }
}
