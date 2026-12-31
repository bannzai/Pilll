import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:mockito/mockito.dart';

/// Firebase に接続せずに、[values] を取得済みの値として返す Fake
class FakeRemoteConfig extends Fake implements FirebaseRemoteConfig {
  FakeRemoteConfig({required this.values});

  /// Remote Config に登録されている値 (キーと値)
  final Map<String, Object> values;

  /// setDefaults に渡された既定値。まだ呼ばれていない時は null
  Map<String, dynamic>? defaultParameters;

  @override
  Map<String, RemoteConfigValue> getAll() => {
        for (final key in values.keys) key: _FakeRemoteConfigValue(value: values[key]!),
      };

  @override
  bool getBool(String key) => values[key]! as bool;

  @override
  int getInt(String key) => values[key]! as int;

  // 本物の getString は、登録されていないキーに RemoteConfigValue.defaultValueForString (空文字) を返す
  @override
  String getString(String key) => values[key] as String? ?? RemoteConfigValue.defaultValueForString;

  @override
  Future<void> setConfigSettings(RemoteConfigSettings remoteConfigSettings) async {}

  @override
  Future<void> setDefaults(Map<String, dynamic> defaultParameters) async => this.defaultParameters = defaultParameters;

  @override
  Future<bool> fetchAndActivate() async => true;

  @override
  Stream<RemoteConfigUpdate> get onConfigUpdated => const Stream.empty();
}

/// [value] を文字列で返すだけの、Remote Config の値の Fake
class _FakeRemoteConfigValue extends Fake implements RemoteConfigValue {
  _FakeRemoteConfigValue({required this.value});

  /// 登録されている値
  final Object value;

  @override
  String asString() => value.toString();
}
