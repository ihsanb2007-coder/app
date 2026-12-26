import 'package:material_ui/material_ui.dart';

import '../../core/models/wellbeing_models.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key, required this.state});

  final AppState state;

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  final _taskController = TextEditingController();
  TaskPriority _priority = TaskPriority.medium;
  final int _estimatedMinutes = 25;

  int _moodScore = 4;
  int _stressScore = 2;
  int _energyScore = 4;
  final _moodNoteController = TextEditingController();

  @override
  void dispose() {
    _taskController.dispose();
    _moodNoteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        // Daily Tasks & Timetable
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Study & Work Planner',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _taskController,
                        decoration: const InputDecoration(
                          hintText: 'Add a task or study block...',
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    DropdownButton<TaskPriority>(
                      value: _priority,
                      items: TaskPriority.values
                          .map(
                            (p) => DropdownMenuItem(
                              value: p,
                              child: Text(p.name.toUpperCase()),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _priority = v);
                      },
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    FilledButton(
                      onPressed: () {
                        widget.state.addTask(
                          _taskController.text,
                          _priority,
                          _estimatedMinutes,
                        );
                        _taskController.clear();
                      },
                      child: const Text('Add'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                ...widget.state.tasks.map(
                  (t) => CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: t.isCompleted,
                    onChanged: (_) => widget.state.toggleTaskCompletion(t.id),
                    title: Text(
                      t.title,
                      style: TextStyle(
                        decoration: t.isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    subtitle: Text(
                      '${t.priority.name.toUpperCase()} • ${t.estimatedMinutes}m • ${t.scheduledTimeLabel ?? 'Flexible'}',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Mood & Wellbeing Check-In
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mood & Wellbeing Check-in',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Private & observational only—not a medical diagnosis.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.slate500,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _ScoreRow(
                  label: 'Mood',
                  value: _moodScore,
                  onChanged: (v) => setState(() => _moodScore = v),
                ),
                _ScoreRow(
                  label: 'Stress',
                  value: _stressScore,
                  onChanged: (v) => setState(() => _stressScore = v),
                ),
                _ScoreRow(
                  label: 'Energy',
                  value: _energyScore,
                  onChanged: (v) => setState(() => _energyScore = v),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: _moodNoteController,
                  decoration: const InputDecoration(
                    labelText: 'Private journal note (optional)',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                FilledButton.icon(
                  onPressed: () {
                    widget.state.addMoodEntry(
                      moodScore: _moodScore,
                      stressScore: _stressScore,
                      energyScore: _energyScore,
                      note: _moodNoteController.text,
                    );
                    _moodNoteController.clear();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Wellbeing check-in saved')),
                    );
                  },
                  icon: const Icon(Icons.favorite_outline),
                  label: const Text('Save Check-in'),
                ),
                if (widget.state.moodEntries.isNotEmpty) ...[
                  const Divider(height: 24),
                  ...widget.state.moodEntries
                      .take(3)
                      .map(
                        (m) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            '${m.dateIso} • Mood ${m.moodScore}/5 • Energy ${m.energyScore}/5 • Stress ${m.stressScore}/5',
                          ),
                          subtitle: m.note != null ? Text(m.note!) : null,
                        ),
                      ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const _BreathingCard(),
      ],
    );
  }
}

class _BreathingCard extends StatefulWidget {
  const _BreathingCard();

  @override
  State<_BreathingCard> createState() => _BreathingCardState();
}

class _BreathingCardState extends State<_BreathingCard> {
  static const _phases = [
    'Inhale (4s)',
    'Hold (4s)',
    'Exhale (4s)',
    'Hold (4s)',
  ];
  bool _running = false;
  int _phaseIndex = 0;
  int _sec = 4;

  Future<void> _toggle() async {
    setState(() => _running = !_running);
    while (_running && mounted) {
      await Future<void>.delayed(const Duration(seconds: 1));
      if (!mounted || !_running) break;
      setState(() {
        if (_sec > 1) {
          _sec--;
        } else {
          _sec = 4;
          _phaseIndex = (_phaseIndex + 1) % _phases.length;
        }
      });
    }
  }

  @override
  void dispose() {
    _running = false;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            const Icon(
              Icons.self_improvement_outlined,
              size: 32,
              color: AppColors.emerald,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mindful Box Breathing',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    _running
                        ? '${_phases[_phaseIndex]} • $_sec s'
                        : '4-4-4-4 calm reset before deep work',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.slate500,
                    ),
                  ),
                ],
              ),
            ),
            FilledButton.tonal(
              onPressed: _toggle,
              child: Text(_running ? 'Stop' : 'Start'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  const _ScoreRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 64, child: Text(label)),
        Expanded(
          child: Slider(
            value: value.toDouble(),
            min: 1,
            max: 5,
            divisions: 4,
            label: '$value',
            onChanged: (v) => onChanged(v.round()),
          ),
        ),
        Text('$value/5'),
      ],
    );
  }
}
