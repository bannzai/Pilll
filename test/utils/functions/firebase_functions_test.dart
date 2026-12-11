import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/entity/inquiry.codegen.dart';
import 'package:pilll/utils/environment.dart';
import 'package:pilll/utils/functions/firebase_functions.dart';

import '../../helper/mock.mocks.dart';

void main() {
  group('#inquiryIsTest', () {
    test('DEBUG ビルドなら flavor が本番でも true', () {
      expect(inquiryIsTest(debugMode: true, flavor: Flavor.PRODUCTION), true);
    });

    test('release ビルドでも dev flavor (pilll-dev) なら true', () {
      expect(inquiryIsTest(debugMode: false, flavor: Flavor.DEVELOP), true);
    });

    test('release ビルドでも local flavor (エミュレータ) なら true', () {
      expect(inquiryIsTest(debugMode: false, flavor: Flavor.LOCAL), true);
    });

    test('release ビルドの本番 flavor なら false', () {
      expect(inquiryIsTest(debugMode: false, flavor: Flavor.PRODUCTION), false);
    });

    test('release ビルドで flavor が未設定なら false', () {
      expect(inquiryIsTest(debugMode: false, flavor: null), false);
    });
  });

  group('#inquiry', () {
    test('DEBUG ビルド (flutter test は kDebugMode が true) では test: true を付けて送る',
        () async {
      final firebaseFunctions = MockFirebaseFunctions();
      final httpsCallable = MockHttpsCallable();
      final httpsCallableResult = MockHttpsCallableResult();
      when(firebaseFunctions.httpsCallable('inquiry'))
          .thenReturn(httpsCallable);
      when(httpsCallable.call(any))
          .thenAnswer((_) async => httpsCallableResult);
      when(httpsCallableResult.data)
          .thenReturn(<dynamic, dynamic>{'inquiryId': 'inquiry-id'});

      expect(
          await firebaseFunctions.inquiry(
            inquiryType: InquiryType.values.first,
            email: 'test@example.com',
            content: 'content',
          ),
          'inquiry-id');
      expect(
          verify(httpsCallable.call(captureAny)).captured.single['test'], true);
    });
  });

  group('#issuePartnerLineLinkCode', () {
    test('応答の url を返す', () async {
      final firebaseFunctions = MockFirebaseFunctions();
      final httpsCallable = MockHttpsCallable();
      final httpsCallableResult = MockHttpsCallableResult();
      when(firebaseFunctions.httpsCallable('issuePartnerLineLinkCode'))
          .thenReturn(httpsCallable);
      when(httpsCallable.call(any))
          .thenAnswer((_) async => httpsCallableResult);
      when(httpsCallableResult.data).thenReturn(<dynamic, dynamic>{
        'url': 'https://line.me/R/oaMessage/%40pilll/?code',
        'expiresDateTime': '2026-12-10T12:30:00.000Z',
      });

      expect(await firebaseFunctions.issuePartnerLineLinkCode(),
          'https://line.me/R/oaMessage/%40pilll/?code');
    });
  });

  group('#fetchPartnerLineLink', () {
    /// fetchPartnerLineLink の関数が data を返す FirebaseFunctions を返す
    MockFirebaseFunctions firebaseFunctionsReturning(
        Map<dynamic, dynamic> data) {
      final firebaseFunctions = MockFirebaseFunctions();
      final httpsCallable = MockHttpsCallable();
      final httpsCallableResult = MockHttpsCallableResult();
      when(firebaseFunctions.httpsCallable('fetchPartnerLineLink'))
          .thenReturn(httpsCallable);
      when(httpsCallable.call(any))
          .thenAnswer((_) async => httpsCallableResult);
      when(httpsCallableResult.data).thenReturn(data);
      return firebaseFunctions;
    }

    test('連携していれば、連携した日時を UTC の DateTime で返す', () async {
      expect(
          await firebaseFunctionsReturning(<dynamic, dynamic>{
            'linkedDateTime': '2026-12-05T01:00:00.000Z',
          }).fetchPartnerLineLink(),
          DateTime.utc(2026, 12, 5, 1));
    });

    test('連携していなければ null を返す', () async {
      expect(
          await firebaseFunctionsReturning(<dynamic, dynamic>{
            'linkedDateTime': null,
          }).fetchPartnerLineLink(),
          isNull);
    });
  });

  group('#unlinkPartnerLine', () {
    test('unlinkPartnerLine の関数を 1 回呼ぶ', () async {
      final firebaseFunctions = MockFirebaseFunctions();
      final httpsCallable = MockHttpsCallable();
      when(firebaseFunctions.httpsCallable('unlinkPartnerLine'))
          .thenReturn(httpsCallable);
      when(httpsCallable.call(any))
          .thenAnswer((_) async => MockHttpsCallableResult());

      await firebaseFunctions.unlinkPartnerLine();

      verify(httpsCallable.call(any)).called(1);
    });
  });

  group('#mapToJSON', () {
    test('フラットなMapを変換できる', () {
      final input = <dynamic, dynamic>{
        'name': 'test',
        'age': 25,
        'active': true,
      };

      final result = mapToJSON(input);

      expect(result, isA<Map<String, dynamic>>());
      expect(result['name'], 'test');
      expect(result['age'], 25);
      expect(result['active'], true);
    });

    test('ネストしたMapを再帰的に変換できる', () {
      final input = <dynamic, dynamic>{
        'user': <dynamic, dynamic>{
          'name': 'test',
          'profile': <dynamic, dynamic>{'bio': 'hello'},
        },
      };

      final result = mapToJSON(input);

      expect(result, isA<Map<String, dynamic>>());
      expect(result['user'], isA<Map<String, dynamic>>());
      expect(result['user']['profile'], isA<Map<String, dynamic>>());
      expect(result['user']['profile']['bio'], 'hello');
    });

    test('List内のMapも変換できる', () {
      final input = <dynamic, dynamic>{
        'items': [
          <dynamic, dynamic>{'id': 1, 'name': 'item1'},
          <dynamic, dynamic>{'id': 2, 'name': 'item2'},
        ],
      };

      final result = mapToJSON(input);

      expect(result['items'], isA<List>());
      expect(result['items'][0], isA<Map<String, dynamic>>());
      expect(result['items'][0]['id'], 1);
      expect(result['items'][1]['name'], 'item2');
    });

    test('List内のプリミティブ値はそのまま保持される', () {
      final input = <dynamic, dynamic>{
        'numbers': [1, 2, 3],
        'strings': ['a', 'b', 'c'],
      };

      final result = mapToJSON(input);

      expect(result['numbers'], [1, 2, 3]);
      expect(result['strings'], ['a', 'b', 'c']);
    });

    test('元のMapを変更しない（純粋関数）', () {
      final input = <dynamic, dynamic>{
        'nested': <dynamic, dynamic>{'value': 'original'},
      };
      final originalNested = input['nested'];

      mapToJSON(input);

      // 元のMapが変更されていないことを確認
      expect(input['nested'], same(originalNested));
    });

    test('空のMapを処理できる', () {
      final input = <dynamic, dynamic>{};

      final result = mapToJSON(input);

      expect(result, isA<Map<String, dynamic>>());
      expect(result.isEmpty, true);
    });

    test('null値を含むMapを処理できる', () {
      final input = <dynamic, dynamic>{'name': 'test', 'value': null};

      final result = mapToJSON(input);

      expect(result['name'], 'test');
      expect(result['value'], null);
    });

    test('数値キーを文字列に変換する', () {
      final input = <dynamic, dynamic>{1: 'one', 2: 'two'};

      final result = mapToJSON(input);

      expect(result['1'], 'one');
      expect(result['2'], 'two');
    });
  });
}
