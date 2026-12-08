import 'package:flutter/material.dart';

import '../../../domain/models/achievement.dart';
import '../view_models/achievement_view_model.dart';

class AchievementScreen extends StatelessWidget {
  const AchievementScreen({super.key, required this.viewModel});

  final AchievementViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final state = viewModel.state;
        if (state.achievements.isEmpty) {
          return Center(
            child: Text(
              state.errorMessage ?? 'Belum ada data pencapaian.',
              textAlign: TextAlign.center,
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (state.errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  state.errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            for (final achievement in state.achievements)
              _AchievementCard(achievement: achievement),
          ],
        );
      },
    );
  }
}

class _AchievementCard extends StatelessWidget {
  const _AchievementCard({required this.achievement});

  final Achievement achievement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isUnlocked = achievement.isUnlocked;
    return Card(
      child: ListTile(
        leading: Icon(
          isUnlocked ? Icons.emoji_events : Icons.lock_outline,
          color: isUnlocked ? const Color(0xFFD97706) : theme.disabledColor,
          size: 30,
        ),
        title: Text(
          achievement.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(achievement.description),
              const SizedBox(height: 4),
              Text(
                isUnlocked
                    ? 'Terbuka pada Jam ${achievement.unlockedAtHour}'
                    : 'Belum terbuka',
                style: TextStyle(
                  color: isUnlocked
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        trailing: Text(
          '+${achievement.rewardCoins} koin',
          style: theme.textTheme.labelLarge,
        ),
        isThreeLine: true,
      ),
    );
  }
}
