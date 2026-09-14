import 'dart:ffi';
import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqlite3/open.dart';

void setupTestSqlite() {
  if (Platform.isLinux) {
    open.overrideFor(OperatingSystem.linux, () {
      final candidates = [
        '/usr/lib64/libsqlite3.so.0',
        '/usr/lib64/libsqlite3.so',
        'libsqlite3.so.0',
        'libsqlite3.so',
        '/usr/lib/x86_64-linux-gnu/libsqlite3.so.0',
        '/usr/lib/libsqlite3.so.0',
      ];
      for (final candidate in candidates) {
        try {
          return DynamicLibrary.open(candidate);
        } catch (_) {}
      }
      return DynamicLibrary.process();
    });
  }
  sqfliteFfiInit();
}

DatabaseFactory get testDatabaseFactory {
  setupTestSqlite();
  return databaseFactoryFfiNoIsolate;
}
