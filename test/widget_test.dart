import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:piaraku/data/services/storage_service.dart';
import 'package:piaraku/dependencies.dart';
import 'package:piaraku/main.dart';

void main() {
  testWidgets('PiaraKu app boots with Day 1 dependencies', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService();
    final deps = await assembleDependencies(storageService: storage);

    await tester.pumpWidget(PiaraKuApp(dependencies: deps));
    await tester.pumpAndSettle();

    expect(find.byType(PiaraKuApp), findsOneWidget);
  });
}
