import 'package:flutter/material.dart';

import 'app_shell_view_model.dart';
import 'widgets/achievement_banner.dart';
import 'widgets/global_app_bar.dart';

/// Shared navigation shell with 4 tabs (Pets, Shop, Expeditions, Achievements),
/// global AppBar, and UI-07 achievement banner.
class MainShellScreen extends StatefulWidget {
  const MainShellScreen({
    super.key,
    required this.viewModel,
    required this.firstNameScreenBuilder,
    required this.petsTabBuilder,
    required this.shopTabBuilder,
    required this.expeditionsTabBuilder,
    required this.achievementsTabBuilder,
    required this.walletScreenBuilder,
  });

  final AppShellViewModel viewModel;
  final WidgetBuilder firstNameScreenBuilder;
  final WidgetBuilder petsTabBuilder;
  final WidgetBuilder shopTabBuilder;
  final WidgetBuilder expeditionsTabBuilder;
  final WidgetBuilder achievementsTabBuilder;
  final WidgetBuilder walletScreenBuilder;

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _currentIndex = 0;

  static const _tabTitles = [
    'Peliharaan',
    'Toko',
    'Ekspedisi',
    'Pencapaian',
  ];

  void _openWallet(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: widget.walletScreenBuilder,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        if (!widget.viewModel.hasStartedGame) {
          return widget.firstNameScreenBuilder(context);
        }

        final banner = widget.viewModel.bannerAchievement;

        return Scaffold(
          appBar: GlobalAppBar(
            title: _tabTitles[_currentIndex],
            coins: widget.viewModel.coins,
            currentHour: widget.viewModel.currentHour,
            currentDay: widget.viewModel.currentDay,
            onCoinTap: () => _openWallet(context),
          ),
          body: Stack(
            children: [
              IndexedStack(
                index: _currentIndex,
                children: [
                  widget.petsTabBuilder(context),
                  widget.shopTabBuilder(context),
                  widget.expeditionsTabBuilder(context),
                  widget.achievementsTabBuilder(context),
                ],
              ),
              if (banner != null)
                Positioned(
                  top: 8,
                  left: 12,
                  right: 12,
                  child: AchievementBanner(
                    achievement: banner,
                    onDismiss: widget.viewModel.dismissBanner,
                  ),
                ),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: (index) {
              setState(() => _currentIndex = index);
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.pets_outlined),
                selectedIcon: Icon(Icons.pets),
                label: 'Peliharaan',
              ),
              NavigationDestination(
                icon: Icon(Icons.storefront_outlined),
                selectedIcon: Icon(Icons.storefront),
                label: 'Toko',
              ),
              NavigationDestination(
                icon: Icon(Icons.explore_outlined),
                selectedIcon: Icon(Icons.explore),
                label: 'Ekspedisi',
              ),
              NavigationDestination(
                icon: Icon(Icons.emoji_events_outlined),
                selectedIcon: Icon(Icons.emoji_events),
                label: 'Pencapaian',
              ),
            ],
          ),
        );
      },
    );
  }
}
