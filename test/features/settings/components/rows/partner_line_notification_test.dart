import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/entity/remote_config_parameter.codegen.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/utils/environment.dart';
import 'package:pilll/components/molecules/premium_badge.dart';
import 'package:pilll/features/settings/components/rows/partner_line_notification.dart';

void main() {
  /// isTrial と isPremium の状態で PartnerLineNotificationRow を表示する Widget を返す。
  /// Remote Config の partnerLineNotificationEnabled は partnerLineNotificationEnabled の値にする
  Widget subject({
    required bool isTrial,
    required bool isPremium,
    bool partnerLineNotificationEnabled = true,
  }) {
    return ProviderScope(
      overrides: [
        remoteConfigParameterProvider.overrideWithValue(RemoteConfigParameter(
            partnerLineNotificationEnabled: partnerLineNotificationEnabled)),
      ],
      child: MaterialApp(
        home: Material(
          child: PartnerLineNotificationRow(
            isTrial: isTrial,
            isPremium: isPremium,
          ),
        ),
      ),
    );
  }

  group('#ListTile', () {
    testWidgets('Remote Config で有効なら行を表示する', (tester) async {
      await tester.pumpWidget(subject(isTrial: false, isPremium: true));

      expect(find.byType(ListTile), findsOneWidget);
    });

    testWidgets('Remote Config で無効なら、プレミアムのユーザーにも行を表示しない', (tester) async {
      await tester.pumpWidget(subject(
          isTrial: false,
          isPremium: true,
          partnerLineNotificationEnabled: false));

      expect(find.byType(ListTile), findsNothing);
      expect(find.byType(Container), findsNothing);
    });

    testWidgets('Remote Config で無効でも、開発用ビルドでは行を表示する', (tester) async {
      Environment.flavor = Flavor.DEVELOP;
      addTearDown(() => Environment.flavor = null);
      await tester.pumpWidget(subject(
          isTrial: false,
          isPremium: true,
          partnerLineNotificationEnabled: false));

      expect(find.byType(ListTile), findsOneWidget);
    });

    testWidgets('Remote Config で無効で、本番用ビルドなら行を表示しない', (tester) async {
      Environment.flavor = Flavor.PRODUCTION;
      addTearDown(() => Environment.flavor = null);
      await tester.pumpWidget(subject(
          isTrial: false,
          isPremium: true,
          partnerLineNotificationEnabled: false));

      expect(find.byType(ListTile), findsNothing);
    });
  });

  group('#canOpenPartnerLineNotificationPage', () {
    test('プレミアムなら、連携が無くても true', () {
      expect(
          canOpenPartnerLineNotificationPage(
              isTrial: false, isPremium: true, partnerLineLinkedDateTime: null),
          isTrue);
    });

    test('トライアル中なら、連携が無くても true', () {
      expect(
          canOpenPartnerLineNotificationPage(
              isTrial: true, isPremium: false, partnerLineLinkedDateTime: null),
          isTrue);
    });

    test('プレミアムでもトライアル中でもなく、連携も無ければ false', () {
      expect(
          canOpenPartnerLineNotificationPage(
              isTrial: false,
              isPremium: false,
              partnerLineLinkedDateTime: null),
          isFalse);
    });

    test('プレミアムでもトライアル中でもなくても、連携が残っていれば true (連携をやめられるようにする)', () {
      expect(
          canOpenPartnerLineNotificationPage(
              isTrial: false,
              isPremium: false,
              partnerLineLinkedDateTime: DateTime.utc(2026, 12, 5)),
          isTrue);
    });
  });

  group('#PremiumBadge', () {
    testWidgets('プレミアムのユーザーにはプレミアムのバッジを表示しない', (tester) async {
      await tester.pumpWidget(subject(isTrial: false, isPremium: true));

      expect(find.byType(PremiumBadge), findsNothing);
    });

    testWidgets('トライアル中のユーザーにはプレミアムのバッジを表示する', (tester) async {
      await tester.pumpWidget(subject(isTrial: true, isPremium: false));

      expect(find.byType(PremiumBadge), findsOneWidget);
    });

    testWidgets('プレミアムでもトライアル中でもないユーザーにはプレミアムのバッジを表示する', (tester) async {
      await tester.pumpWidget(subject(isTrial: false, isPremium: false));

      expect(find.byType(PremiumBadge), findsOneWidget);
    });
  });
}
