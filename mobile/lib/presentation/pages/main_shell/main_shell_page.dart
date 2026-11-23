import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/locator.dart';
import '../../../data/contracts/notifications/notifications_contract.dart';
import '../../widgets/navigation/hesperis_tab_bar.dart';

/// Hosts the 5 main tabs; each keeps its own navigation stack.
class MainShellPage extends StatefulWidget {
  const MainShellPage({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  State<MainShellPage> createState() => _MainShellPageState();
}

class _MainShellPageState extends State<MainShellPage> {
  @override
  void initState() {
    super.initState();
    // Ask for notifications once the home screen is visible, if the user
    // has never answered (skipped in onboarding or restored an account).
    Future<void>.delayed(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      unawaited(locator<NotificationsContract>().promptIfUndecided());
    });
  }

  @override
  Widget build(BuildContext context) {
    final shell = widget.shell;
    return Scaffold(
      extendBody: true,
      body: shell,
      bottomNavigationBar: HesperisTabBar(
        currentIndex: shell.currentIndex,
        onTap: (index) =>
            shell.goBranch(index, initialLocation: index == shell.currentIndex),
      ),
    );
  }
}
