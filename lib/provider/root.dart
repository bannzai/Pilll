import 'package:pilll/provider/database.dart';
import 'package:riverpod/riverpod.dart';

/// エラー画面の再読み込みで作り直す provider。Firestore を読む provider はすべて databaseProvider に依存するため、作り直すと読み込みがやり直される
Provider<DatabaseConnection> get refreshAppProvider => databaseProvider;
