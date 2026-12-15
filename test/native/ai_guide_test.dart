import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/error/alert_error.dart';
import 'package:pilll/native/ai_guide.dart';
import 'package:pilll/native/channel.dart';

void main() {
  group('#requestAIGuideAnswer', () {
    test('iOS が success を返した時は、文章を text で渡し、answer の中身を返す', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final methodCalls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(methodChannel, (call) async {
        methodCalls.add(call);
        return {
          'result': 'success',
          'answer': {
            'operation': 'changeTodayPillNumber',
            'pillNumberInPillSheet': 15,
          },
        };
      });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(methodChannel, null),
      );

      expect(await requestAIGuideAnswer(text: '今日は15番にして'), {
        'operation': 'changeTodayPillNumber',
        'pillNumberInPillSheet': 15,
      });
      expect(methodCalls.single.method, 'requestAIGuideAnswer');
      expect(methodCalls.single.arguments, {'text': '今日は15番にして'});
    });

    test('iOS が failure を返した時は、iOS のメッセージをそのまま持つ AlertError を投げる', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        methodChannel,
        (call) async => {
          'result': 'failure',
          'message': 'model is not ready',
        },
      );
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(methodChannel, null),
      );

      await expectLater(
        requestAIGuideAnswer(text: '今日は15番にして'),
        throwsA(
          isA<AlertError>().having(
            (error) => error.displayedMessage,
            'displayedMessage',
            'model is not ready',
          ),
        ),
      );
    });

    test('MethodChannel の応答が null の時は、メソッド名を持つ AlertError を投げる', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(methodChannel, (call) async => null);
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(methodChannel, null),
      );

      await expectLater(
        requestAIGuideAnswer(text: '今日は15番にして'),
        throwsA(
          isA<AlertError>().having(
            (error) => error.displayedMessage,
            'displayedMessage',
            'requestAIGuideAnswer returned null',
          ),
        ),
      );
    });
  });

  group('#isAIGuideAvailable', () {
    test('iOS 以外では、ネイティブを呼ばずに false を返す', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final methodCalls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(methodChannel, (call) async {
        methodCalls.add(call);
        return {'result': 'success', 'isAIGuideAvailable': true};
      });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(methodChannel, null),
      );

      expect(await isAIGuideAvailable(), false);
      expect(methodCalls, isEmpty);
    });

    group('iOS', () {
      /// iOS の端末として [isAIGuideAvailable] を呼び、ネイティブが [response] を返した時の結果と、呼ばれたメソッドを返す
      Future<(bool, List<MethodCall>)> isAIGuideAvailableOnIOS({
        required Map<String, dynamic>? response,
      }) async {
        TestWidgetsFlutterBinding.ensureInitialized();
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final methodCalls = <MethodCall>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(methodChannel, (call) async {
          methodCalls.add(call);
          return response;
        });
        addTearDown(
          () => TestDefaultBinaryMessengerBinding
              .instance.defaultBinaryMessenger
              .setMockMethodCallHandler(methodChannel, null),
        );
        return (await isAIGuideAvailable(), methodCalls);
      }

      test('ネイティブが isAIGuideAvailable: true を返した時は true を返す', () async {
        final (isAvailable, methodCalls) = await isAIGuideAvailableOnIOS(
          response: {'isAIGuideAvailable': true},
        );

        expect(isAvailable, true);
        expect(methodCalls.single.method, 'isAIGuideAvailable');
      });

      test('ネイティブが isAIGuideAvailable: false を返した時は false を返す', () async {
        final (isAvailable, _) = await isAIGuideAvailableOnIOS(
          response: {'isAIGuideAvailable': false},
        );

        expect(isAvailable, false);
      });

      test('MethodChannel の応答が null の時は false を返す', () async {
        final (isAvailable, methodCalls) = await isAIGuideAvailableOnIOS(
          response: null,
        );

        expect(isAvailable, false);
        expect(methodCalls.single.method, 'isAIGuideAvailable');
      });
    });
  });
}
