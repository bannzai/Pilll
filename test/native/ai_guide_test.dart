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
  });
}
