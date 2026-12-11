import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/record/util/request_in_app_review.dart';
import 'package:pilll/utils/shared_preference/keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helper/fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group("#requestInAppReviewAtMostOnce", () {
    group("ja 以外の端末", () {
      test("2 回続けて呼んだ時、requestReview が呼ばれるのは 1 回目だけ", () async {
        SharedPreferences.setMockInitialValues({});
        final sharedPreferences = await SharedPreferences.getInstance();
        final inAppReview = FakeInAppReview(fakeIsAvailable: true, fakeRequestReviewError: null);

        await requestInAppReviewAtMostOnce(localeName: 'en_US', inAppReview: inAppReview, sharedPreferences: sharedPreferences);
        await requestInAppReviewAtMostOnce(localeName: 'en_US', inAppReview: inAppReview, sharedPreferences: sharedPreferences);

        expect(inAppReview.requestReviewCallCount, 1);
        expect(sharedPreferences.getBool(BoolKey.isAlreadyRequestedInAppReview), true);
      });

      test("前の呼び出しが isAvailable を待っている間に次の呼び出しが来た時も、requestReview が呼ばれるのは 1 回だけ", () async {
        SharedPreferences.setMockInitialValues({});
        final sharedPreferences = await SharedPreferences.getInstance();
        final inAppReview = FakeInAppReview(fakeIsAvailable: true, fakeRequestReviewError: null);

        await Future.wait([
          requestInAppReviewAtMostOnce(localeName: 'en_US', inAppReview: inAppReview, sharedPreferences: sharedPreferences),
          requestInAppReviewAtMostOnce(localeName: 'en_US', inAppReview: inAppReview, sharedPreferences: sharedPreferences),
        ]);

        expect(inAppReview.requestReviewCallCount, 1);
      });

      test("以前の起動で既に依頼済みの時は requestReview を呼ばない", () async {
        SharedPreferences.setMockInitialValues({BoolKey.isAlreadyRequestedInAppReview: true});
        final inAppReview = FakeInAppReview(fakeIsAvailable: true, fakeRequestReviewError: null);

        await requestInAppReviewAtMostOnce(localeName: 'en_US', inAppReview: inAppReview, sharedPreferences: await SharedPreferences.getInstance());

        expect(inAppReview.requestReviewCallCount, 0);
      });

      test("isAvailable が false の時は requestReview を呼ばず、依頼済みにもしない", () async {
        SharedPreferences.setMockInitialValues({});
        final sharedPreferences = await SharedPreferences.getInstance();
        final inAppReview = FakeInAppReview(fakeIsAvailable: false, fakeRequestReviewError: null);

        await requestInAppReviewAtMostOnce(localeName: 'en_US', inAppReview: inAppReview, sharedPreferences: sharedPreferences);

        expect(inAppReview.requestReviewCallCount, 0);
        expect(sharedPreferences.getBool(BoolKey.isAlreadyRequestedInAppReview), null);
      });

      test("requestReview が例外で終わった時も依頼済みの印は残り、次の呼び出しでは requestReview を呼ばない", () async {
        SharedPreferences.setMockInitialValues({});
        final sharedPreferences = await SharedPreferences.getInstance();
        final inAppReview = FakeInAppReview(fakeIsAvailable: true, fakeRequestReviewError: Exception('requestReview failed'));

        await expectLater(
          requestInAppReviewAtMostOnce(localeName: 'en_US', inAppReview: inAppReview, sharedPreferences: sharedPreferences),
          throwsException,
        );
        expect(sharedPreferences.getBool(BoolKey.isAlreadyRequestedInAppReview), true);

        await requestInAppReviewAtMostOnce(localeName: 'en_US', inAppReview: inAppReview, sharedPreferences: sharedPreferences);

        expect(inAppReview.requestReviewCallCount, 1);
      });

      test("服用の記録の数は数えない", () async {
        SharedPreferences.setMockInitialValues({});
        final sharedPreferences = await SharedPreferences.getInstance();
        await requestInAppReviewAtMostOnce(
          localeName: 'en_US',
          inAppReview: FakeInAppReview(fakeIsAvailable: true, fakeRequestReviewError: null),
          sharedPreferences: sharedPreferences,
        );

        expect(sharedPreferences.getInt(IntKey.totalCountOfActionForTakenPill), null);
      });
    });

    group("ja の端末", () {
      test("事前の質問に「良い」と答えた後に 2 回続けて呼んだ時、requestReview が呼ばれるのは 1 回目だけで、服用の記録の数は 2 回とも加算される", () async {
        SharedPreferences.setMockInitialValues({BoolKey.isPreStoreReviewGoodAnswer: true, IntKey.totalCountOfActionForTakenPill: 10});
        final sharedPreferences = await SharedPreferences.getInstance();
        final inAppReview = FakeInAppReview(fakeIsAvailable: true, fakeRequestReviewError: null);

        await requestInAppReviewAtMostOnce(localeName: 'ja_JP', inAppReview: inAppReview, sharedPreferences: sharedPreferences);
        await requestInAppReviewAtMostOnce(localeName: 'ja_JP', inAppReview: inAppReview, sharedPreferences: sharedPreferences);

        expect(inAppReview.requestReviewCallCount, 1);
        expect(sharedPreferences.getInt(IntKey.totalCountOfActionForTakenPill), 12);
      });

      test("事前の質問に「良い」と答えていない時は requestReview を呼ばず、服用の記録の数は加算される", () async {
        SharedPreferences.setMockInitialValues({});
        final sharedPreferences = await SharedPreferences.getInstance();
        final inAppReview = FakeInAppReview(fakeIsAvailable: true, fakeRequestReviewError: null);

        await requestInAppReviewAtMostOnce(localeName: 'ja_JP', inAppReview: inAppReview, sharedPreferences: sharedPreferences);

        expect(inAppReview.requestReviewCallCount, 0);
        expect(sharedPreferences.getInt(IntKey.totalCountOfActionForTakenPill), 1);
        expect(sharedPreferences.getBool(BoolKey.isAlreadyRequestedInAppReview), null);
      });

      test("事前の質問に「良い」以外で答えた時は requestReview を呼ばない", () async {
        SharedPreferences.setMockInitialValues({BoolKey.isPreStoreReviewGoodAnswer: false});
        final inAppReview = FakeInAppReview(fakeIsAvailable: true, fakeRequestReviewError: null);

        await requestInAppReviewAtMostOnce(localeName: 'ja_JP', inAppReview: inAppReview, sharedPreferences: await SharedPreferences.getInstance());

        expect(inAppReview.requestReviewCallCount, 0);
      });
    });
  });
}
