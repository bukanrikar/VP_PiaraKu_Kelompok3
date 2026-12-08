import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:piaraku/data/repositories/achievement_repository_impl.dart';
import 'package:piaraku/data/repositories/expedition_repository_impl.dart';
import 'package:piaraku/dependencies.dart';
import 'package:piaraku/domain/use_cases/expeditions/achievement_tracker.dart';
import 'package:piaraku/ui/expeditions/views/achievement_screen.dart';
import 'package:piaraku/ui/expeditions/views/expedition_screen.dart';

void main() {
  testWidgets('registers Module C repositories, evaluator, and screens', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final dependencies = await assembleDependencies();
    late Widget expeditionsScreen;
    late Widget achievementsScreen;

    expect(dependencies.expeditionRepository, isA<ExpeditionRepositoryImpl>());
    expect(
      dependencies.achievementRepository,
      isA<AchievementRepositoryImpl>(),
    );
    expect(dependencies.achievementEvaluator, isA<AchievementTracker>());

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            expeditionsScreen = dependencies.expeditionsTabBuilder(context);
            achievementsScreen = dependencies.achievementsTabBuilder(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(expeditionsScreen, isA<ExpeditionTab>());
    expect(achievementsScreen, isA<AchievementTab>());
  });
}
