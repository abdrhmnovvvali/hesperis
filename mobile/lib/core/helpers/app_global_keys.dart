import 'package:flutter/material.dart';

class AppGlobalKeys {
  factory AppGlobalKeys() => _instance;
  AppGlobalKeys._();

  static final AppGlobalKeys _instance = AppGlobalKeys._();

  final navigatorKey = GlobalKey<NavigatorState>();
  final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

  BuildContext? get context => navigatorKey.currentContext;
  ScaffoldMessengerState? get scaffoldMessengerState =>
      scaffoldMessengerKey.currentState;
}
