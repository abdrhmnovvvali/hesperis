import 'package:hive_ce/hive.dart';

/// Opens a `Box<String>` on first use (feature boxes aren't opened at
/// startup) and reuses it afterwards.
class LazyStringBox {
  LazyStringBox(this.name);

  final String name;
  Future<Box<String>>? _box;

  Future<Box<String>> get box => _box ??= Hive.isBoxOpen(name)
      ? Future.value(Hive.box<String>(name))
      : Hive.openBox<String>(name);
}
