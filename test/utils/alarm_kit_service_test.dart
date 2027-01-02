import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/utils/alarm_kit_service.dart';

void main() {
  /// 端末の種類とネイティブ側の応答を差し替え、呼ばれたネイティブ側のメソッド名が追加されていくリストを返す
  List<String> mockAlarmKit({required TargetPlatform platform, required Map<String, Object?> response}) {
    TestWidgetsFlutterBinding.ensureInitialized();
    debugDefaultTargetPlatformOverride = platform;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    final calledMethods = <String>[];
    const channel = MethodChannel('method.channel.MizukiOhashi.Pilll');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calledMethods.add(call.method);
      return response;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    return calledMethods;
  }

  group("#getAuthorizationStatus", () {
    test("iOS の時は、ネイティブ側の許可の状態を返す", () async {
      final calledMethods = mockAlarmKit(
        platform: TargetPlatform.iOS,
        response: {'result': 'success', 'authorizationStatus': 'authorized'},
      );

      expect(await AlarmKitService.getAuthorizationStatus(), AlarmKitAuthorizationStatus.authorized);
      expect(calledMethods, ['getAlarmKitAuthorizationStatus']);
    });

    test("Android の時は、ネイティブ側を呼ばずに利用不可を返す", () async {
      final calledMethods = mockAlarmKit(
        platform: TargetPlatform.android,
        response: {'result': 'success', 'authorizationStatus': 'authorized'},
      );

      expect(await AlarmKitService.getAuthorizationStatus(), AlarmKitAuthorizationStatus.notAvailable);
      expect(calledMethods, isEmpty);
    });
  });

  group("#requestPermission", () {
    for (final authorized in [true, false]) {
      test("iOS で${authorized ? "許可された" : "拒否された"}時は、$authorized を返す", () async {
        final calledMethods = mockAlarmKit(
          platform: TargetPlatform.iOS,
          response: {'result': 'success', 'authorized': authorized},
        );

        expect(await AlarmKitService.requestPermission(), authorized);
        expect(calledMethods, ['requestAlarmKitPermission']);
      });
    }

    test("Android の時は、ネイティブ側を呼ばずに false を返す", () async {
      final calledMethods = mockAlarmKit(
        platform: TargetPlatform.android,
        response: {'result': 'success', 'authorized': true},
      );

      expect(await AlarmKitService.requestPermission(), false);
      expect(calledMethods, isEmpty);
    });
  });

  group("#cancelAllMedicationReminders", () {
    test("iOS の時は、ネイティブ側のアラームの全解除を呼ぶ", () async {
      final calledMethods = mockAlarmKit(platform: TargetPlatform.iOS, response: {'result': 'success'});

      await AlarmKitService.cancelAllMedicationReminders();
      expect(calledMethods, ['cancelAllAlarmKitReminders']);
    });

    test("Android の時は、ネイティブ側を呼ばない", () async {
      final calledMethods = mockAlarmKit(platform: TargetPlatform.android, response: {'result': 'success'});

      await AlarmKitService.cancelAllMedicationReminders();
      expect(calledMethods, isEmpty);
    });
  });

  group("#stopAllAlarms", () {
    test("iOS の時は、ネイティブ側のアラームの全停止を呼ぶ", () async {
      final calledMethods = mockAlarmKit(platform: TargetPlatform.iOS, response: {'result': 'success'});

      await AlarmKitService.stopAllAlarms();
      expect(calledMethods, ['stopAllAlarmKitAlarms']);
    });

    test("Android の時は、ネイティブ側を呼ばない", () async {
      final calledMethods = mockAlarmKit(platform: TargetPlatform.android, response: {'result': 'success'});

      await AlarmKitService.stopAllAlarms();
      expect(calledMethods, isEmpty);
    });
  });
}
