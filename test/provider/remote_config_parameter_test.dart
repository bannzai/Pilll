import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/entity/remote_config_parameter.codegen.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/utils/remote_config.dart';

import '../helper/remote_config.dart';

void main() {
  group('#remoteConfigParameterProvider', () {
    /// Remote Config に [values] が登録されている時に、アプリが使う値を返す
    RemoteConfigParameter read({required Map<String, Object> values}) {
      remoteConfig = FakeRemoteConfig(values: values);
      final container = ProviderContainer();
      addTearDown(container.dispose);
      return container.read(remoteConfigParameterProvider);
    }

    test('purchaseCancelSurveyEnabled だけを false で登録した時は、購入の取り消しの理由だけを聞かない', () {
      final parameter = read(values: {'purchaseCancelSurveyEnabled': false});
      expect(parameter.purchaseCancelSurveyEnabled, isFalse);
      expect(parameter.unsubscribeSurveyEnabled, isTrue);
    });

    test('unsubscribeSurveyEnabled だけを false で登録した時は、自動更新を止めた理由だけを聞かない', () {
      final parameter = read(values: {'unsubscribeSurveyEnabled': false});
      expect(parameter.purchaseCancelSurveyEnabled, isTrue);
      expect(parameter.unsubscribeSurveyEnabled, isFalse);
    });

    test('登録が無い時は、どちらの理由も聞く', () {
      final parameter = read(values: {});
      expect(parameter.purchaseCancelSurveyEnabled, isTrue);
      expect(parameter.unsubscribeSurveyEnabled, isTrue);
    });
  });
}
