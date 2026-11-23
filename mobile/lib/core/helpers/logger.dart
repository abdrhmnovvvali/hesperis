import 'dart:developer' as dev;

import '../enums/log_type.dart';
import 'configs.dart';

const log = Logger();

class Logger {
  const Logger();

  static const Map<LogType, String> _logTypes = {
    LogType.debug: 'DEBUG: 🐞',
    LogType.info: 'INFO: 📝',
    LogType.warning: 'WARNING: ℹ️',
    LogType.error: 'ERROR: ❌',
    LogType.success: 'SUCCESS: ✅',
  };

  void _log(String message, LogType type) {
    if (Configs.enableLogging) dev.log(message, name: _logTypes[type]!);
  }

  void debug(String message) => _log(message, LogType.debug);
  void info(String message) => _log(message, LogType.info);
  void warning(String message) => _log(message, LogType.warning);
  void error(String message) => _log(message, LogType.error);
  void success(String message) => _log(message, LogType.success);
}
