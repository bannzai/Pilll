import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/provider/partner_line_link.dart';

import '../helper/mock.mocks.dart';

void main() {
  group('#IssuePartnerLineLinkCode', () {
    test('issuePartnerLineLinkCode の関数を呼び、返ってきた招待のリンクを返す', () async {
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

      expect(
          await IssuePartnerLineLinkCode(firebaseFunctions: firebaseFunctions)
              .call(),
          'https://line.me/R/oaMessage/%40pilll/?code');
    });

    test('関数が例外を投げたら、そのまま例外を投げる', () async {
      final firebaseFunctions = MockFirebaseFunctions();
      final httpsCallable = MockHttpsCallable();
      when(firebaseFunctions.httpsCallable('issuePartnerLineLinkCode'))
          .thenReturn(httpsCallable);
      when(httpsCallable.call(any)).thenThrow(Exception('permission-denied'));

      expect(
          () => IssuePartnerLineLinkCode(firebaseFunctions: firebaseFunctions)
              .call(),
          throwsException);
    });
  });

  group('#UnlinkPartnerLine', () {
    test('unlinkPartnerLine の関数を 1 回呼ぶ', () async {
      final firebaseFunctions = MockFirebaseFunctions();
      final httpsCallable = MockHttpsCallable();
      when(firebaseFunctions.httpsCallable('unlinkPartnerLine'))
          .thenReturn(httpsCallable);
      when(httpsCallable.call(any))
          .thenAnswer((_) async => MockHttpsCallableResult());

      await UnlinkPartnerLine(firebaseFunctions: firebaseFunctions).call();

      verify(httpsCallable.call(any)).called(1);
    });
  });
}
