import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/utils/remote_config.dart';

import '../helper/remote_config.dart';

void main() {
  group('#setupRemoteConfig', () {
    test('取り消しと停止の理由を聞く画面の既定値を、聞く設定で登録する', () async {
      final fakeRemoteConfig = FakeRemoteConfig(values: {});
      remoteConfig = fakeRemoteConfig;
      await setupRemoteConfig();

      expect(fakeRemoteConfig.defaultParameters, containsPair('purchaseCancelSurveyEnabled', true));
      expect(fakeRemoteConfig.defaultParameters, containsPair('unsubscribeSurveyEnabled', true));
    });
  });
}
