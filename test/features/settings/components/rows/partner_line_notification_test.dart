import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/components/molecules/premium_badge.dart';
import 'package:pilll/features/settings/components/rows/partner_line_notification.dart';

void main() {
  /// isTrial と isPremium の状態で PartnerLineNotificationRow を表示する Widget を返す
  Widget subject({required bool isTrial, required bool isPremium}) {
    return MaterialApp(
      home: Material(
        child: PartnerLineNotificationRow(
          isTrial: isTrial,
          isPremium: isPremium,
        ),
      ),
    );
  }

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
