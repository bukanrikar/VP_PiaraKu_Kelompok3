import 'package:flutter/material.dart';

import '../../../domain/models/achievement.dart';

class AchievementCard extends StatelessWidget {
  const AchievementCard({super.key, required this.achievement});

  final Achievement achievement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isUnlocked = achievement.isUnlocked;
    final unlockHour = achievement.unlockedAtHour;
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
                isUnlocked && unlockHour != null
                    ? 'Terbuka pada Jam $unlockHour'
                    : isUnlocked
                    ? 'Terbuka'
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
