import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/entity/weekday.dart';
import 'package:pilll/features/home/page.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/components/page/horizontal_safe_area_page.dart';

/// 未来の予定 (無料機能) の説明と「実際に試す」導線を持つヘルプページ。
class FutureScheduleHelpPage extends ConsumerWidget {
  const FutureScheduleHelpPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return horizontalSafeAreaPage(
      scaffold: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(L.futureScheduleFeatureAppealTitle),
          backgroundColor: AppColors.background,
          leading: IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: SvgPicture.asset(
                  'images/hospital.svg',
                  width: 80,
                  height: 80,
                  colorFilter: const ColorFilter.mode(AppColors.primary, BlendMode.srcIn),
                ),
              ),
              const SizedBox(height: 32),
              Center(
                child: Text(
                  L.futureScheduleFeatureAppealHeadline,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    fontFamily: FontFamily.japanese,
                    color: TextColor.main,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _featureCard(icon: Icons.event, text: L.futureScheduleFeatureAppealPoint1),
              const SizedBox(height: 8),
              _featureCard(icon: Icons.local_hospital, text: L.futureScheduleFeatureAppealPoint2),
              const SizedBox(height: 8),
              _featureCard(icon: Icons.alarm, text: L.futureScheduleFeatureAppealPoint3),
              const SizedBox(height: 28),
              Text(
                L.featureAppealLocationLabel,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  fontFamily: FontFamily.japanese,
                  color: TextColor.darkGray,
                ),
              ),
              const SizedBox(height: 8),
              _mockTabBar(selectedIndex: 2),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Center(child: Icon(Icons.arrow_downward, size: 28, color: AppColors.primary)),
              ),
              _mockCalendar(),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: PrimaryButton(
              text: L.featureAppealTryFeature,
              onPressed: () async {
                analytics.logEvent(
                  name: 'feature_appeal_try_tapped',
                  parameters: {
                    'feature_key': 'future_schedule',
                    'feature_type': 'free',
                    'is_paywall_shown': 0,
                  },
                );
                final tabController = ref.read(homeTabControllerProvider);
                Navigator.of(context).popUntil((r) => r.isFirst);
                tabController?.animateTo(HomePageTabType.calendar.index);
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _mockCalendar() {
    final today = DateTime.now();
    final todayWeekday = today.weekday % 7;
    final weekStart = today.subtract(Duration(days: todayWeekday));
    // 明日が同じ週内に収まる場合のみ表示 (土曜日の場合 tomorrowWeekday=7 となり範囲外)。
    final tomorrowWeekday = todayWeekday + 1;

    return Container(
      clipBehavior: Clip.none,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary, width: 1.5),
      ),
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (var i = 0; i < 7; i++)
                SizedBox(
                  width: 36,
                  child: Center(
                    // 曜日の略記が幅に収まらない言語でも 1 行のまま出すため、縮小する
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        Weekday.values[i].weekdayString(),
                        style: TextStyle(
                          fontSize: 11,
                          fontFamily: FontFamily.japanese,
                          fontWeight: FontWeight.w600,
                          color: i == 0 ? Colors.red.shade300 : (i == 6 ? Colors.blue.shade300 : TextColor.darkGray),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (var i = 0; i < 7; i++)
                SizedBox(
                  width: 36,
                  height: 40,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // 今日マーカー。lib/components/organisms/calendar/day/calendar_day_tile.dart
                      // と同じ「AppColors.primary 塗りつぶし円 + 白文字」スタイル。
                      if (i == todayWeekday)
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      // 明日マーカー。未来の予定を追加するタップ対象を示す「空洞円」。
                      if (i == tomorrowWeekday)
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.primary, width: 2),
                          ),
                        ),
                      Text(
                        '${weekStart.add(Duration(days: i)).day}',
                        style: TextStyle(
                          fontSize: 14,
                          fontFamily: FontFamily.number,
                          fontWeight: (i == todayWeekday || i == tomorrowWeekday) ? FontWeight.w700 : FontWeight.w400,
                          color: i == todayWeekday ? AppColors.white : (i == tomorrowWeekday ? AppColors.primary : TextColor.main),
                        ),
                      ),
                      if (i == tomorrowWeekday)
                        const Positioned(
                          bottom: 0,
                          right: -4,
                          child: Icon(Icons.touch_app, size: 22, color: AppColors.primary),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _mockTabBar({required int selectedIndex}) {
    final tabs = [
      (icon: 'images/tab_icon_pill_enable.svg', disabledIcon: 'images/tab_icon_pill_disable.svg', label: L.pill),
      (icon: 'images/menstruation.svg', disabledIcon: 'images/menstruation_disable.svg', label: L.menstruation),
      (icon: 'images/tab_icon_calendar_enable.svg', disabledIcon: 'images/tab_icon_calendar_disable.svg', label: L.calendar),
      (icon: 'images/tab_icon_setting_enable.svg', disabledIcon: 'images/tab_icon_setting_disable.svg', label: L.settings),
    ];
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (var i = 0; i < tabs.length; i++)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration:
                      i == selectedIndex ? BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.primary, width: 2)) : null,
                  child: SvgPicture.asset(
                    i == selectedIndex ? tabs[i].icon : tabs[i].disabledIcon,
                    width: 24,
                    height: 24,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tabs[i].label,
                  style: TextStyle(
                    fontSize: 10,
                    fontFamily: FontFamily.japanese,
                    color: i == selectedIndex ? AppColors.primary : TextColor.darkGray,
                    fontWeight: i == selectedIndex ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _featureCard({required IconData icon, required String text}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 22, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 14,
                fontFamily: FontFamily.japanese,
                fontWeight: FontWeight.w500,
                color: TextColor.main,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// FirebaseAnalyticsObserver が自動で screen_view を送信するため、
/// RouteSettings.name は必ず設定する (lib/app.dart で MaterialApp に登録済み)。
extension FutureScheduleHelpPageRoute on FutureScheduleHelpPage {
  static Route<dynamic> route() => MaterialPageRoute(
        settings: const RouteSettings(name: 'FutureScheduleHelpPage'),
        builder: (_) => const FutureScheduleHelpPage(),
      );
}
