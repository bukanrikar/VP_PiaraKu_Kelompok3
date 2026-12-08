import 'package:flutter/material.dart';

import '../view_models/achievement_view_model.dart';
import '../widgets/achievement_card.dart';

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
              AchievementCard(achievement: achievement),
          ],
        );
      },
    );
  }
}
