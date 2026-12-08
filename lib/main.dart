import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'dependencies.dart';
import 'ui/shared/app_shell_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final deps = await assembleDependencies();
  runApp(PiaraKuApp(dependencies: deps));
}

class PiaraKuApp extends StatelessWidget {
  const PiaraKuApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppDependencies>.value(value: dependencies),
        ChangeNotifierProvider<AppShellViewModel>.value(
          value: dependencies.appShellViewModel,
        ),
      ],
      child: MaterialApp(
        title: 'PiaraKu',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0D9488)),
          useMaterial3: true,
        ),
        home: dependencies.buildRootScreen(),
      ),
    );
  }
}
