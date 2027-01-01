import 'package:flutter_svg/flutter_svg.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:flutter/material.dart';
import 'package:pilll/utils/formatter/date_time_formatter.dart';

class CalendarPageTitle extends StatelessWidget {
  final DateTime displayedMonth;
  final ValueNotifier<int> page;
  final PageController pageController;

  /// [pageController] が動かす月のカレンダーのページ数。[page] が最初か最後のページの時は、その先へ進むボタンを無効にする。
  final int pageCount;

  const CalendarPageTitle({
    super.key,
    required this.displayedMonth,
    required this.page,
    required this.pageController,
    required this.pageCount,
  });

  @override
  Widget build(BuildContext context) {
    final isFirstPage = page.value <= 0;
    final isLastPage = page.value >= pageCount - 1;
    final disabledColorFilter = ColorFilter.mode(Theme.of(context).disabledColor, BlendMode.srcIn);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: SvgPicture.asset(
            'images/arrow_left.svg',
            colorFilter: isFirstPage ? disabledColorFilter : null,
          ),
          onPressed: isFirstPage
              ? null
              : () {
                  final previousMonthIndex = page.value - 1;

                  analytics.logEvent(
                    name: 'pressed_previous_month',
                    parameters: {
                      'current_index': page.value,
                      'previous_index': previousMonthIndex,
                    },
                  );

                  pageController.jumpToPage(previousMonthIndex);
                  page.value = previousMonthIndex;
                },
        ),
        Text(
          _displayMonthString,
          style: const TextStyle(
            color: TextColor.main,
            fontFamily: FontFamily.japanese,
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        IconButton(
          icon: SvgPicture.asset(
            'images/arrow_right.svg',
            colorFilter: isLastPage ? disabledColorFilter : null,
          ),
          onPressed: isLastPage
              ? null
              : () {
                  final nextMonthIndex = page.value + 1;

                  analytics.logEvent(
                    name: 'pressed_next_month',
                    parameters: {
                      'current_index': page.value,
                      'next_index': nextMonthIndex,
                    },
                  );

                  pageController.jumpToPage(nextMonthIndex);
                  page.value = nextMonthIndex;
                },
        ),
      ],
    );
  }

  String get _displayMonthString => DateTimeFormatter.yearAndMonth(displayedMonth);
}
