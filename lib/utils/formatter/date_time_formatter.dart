import 'dart:io';

import 'package:intl/intl.dart';

/// 画面に表示する日付・時刻の文字列を作る。
/// 表示用のフォーマッタは locale を渡さず、[Intl.defaultLocale] (AppLocalizationResolver が画面の文言と同じ言語に設定する) の書式で返す。
/// [Platform.localeName] (端末の言語) を使うと、端末の言語とアプリの表示言語が異なる時に 1 つの画面に 2 つの言語が混ざるため
class DateTimeFormatter {
  static String militaryTime(DateTime dateTime) {
    var formatter = NumberFormat('00');
    return '${formatter.format(dateTime.hour)}:${formatter.format(dateTime.minute)}';
  }

  static String yearAndMonth(DateTime dateTime) {
    return DateFormat(DateFormat.YEAR_ABBR_MONTH).format(dateTime);
  }

  static String yearAndMonthAndDay(DateTime dateTime) {
    return DateFormat(DateFormat.YEAR_ABBR_MONTH_DAY).format(dateTime);
  }

  /// 月の見出し用に、表示言語に応じた省略形の月名を返す。
  static String abbreviatedMonth(DateTime dateTime) {
    return DateFormat(DateFormat.ABBR_MONTH).format(dateTime);
  }

  /// 曜日付きの月日を [Intl.defaultLocale] (画面の文言と同じ言語) の書式で返す。
  /// ja は月日の並びが一定で取り違えないため数字の書式にし、ja 以外は並びが言語で異なり月と日の区別が付きにくいため月名の省略形にする
  static String monthAndWeekday(DateTime dateTime) {
    return DateFormat(
      Intl.shortLocale(Intl.getCurrentLocale()) == 'ja' ? DateFormat.NUM_MONTH_WEEKDAY_DAY : DateFormat.ABBR_MONTH_WEEKDAY_DAY,
    ).format(dateTime);
  }

  /// 月日を [Intl.defaultLocale] (画面の文言と同じ言語) の数字の書式で返す。
  /// ピルシートの日付表示モードの狭いセルでも使うため、月名にしない
  static String monthAndDay(DateTime dateTime) {
    return DateFormat(DateFormat.NUM_MONTH_DAY).format(dateTime);
  }

  /// 月日の後ろに曜日の省略形を括弧で添えて返す (ja では「12/7(月)」)
  static String monthAndDayWithShortWeekday(DateTime dateTime) {
    return '${monthAndDay(dateTime)}(${shortWeekday(dateTime)})';
  }

  // 2022/01/08
  static String slashYearAndMonthAndDay(DateTime dateTime) {
    return DateFormat('yyyy/MM/dd').format(dateTime);
  }

  // 2022/01/08 12:20
  static String slashYearAndMonthAndDayAndTime(DateTime dateTime) {
    final date = slashYearAndMonthAndDay(dateTime);
    final time = hourAndMinute(dateTime);
    return '$date $time';
  }

  // 2022/01
  static String slashYearAndMonth(DateTime dateTime) {
    return DateFormat('yyyy/MM').format(dateTime);
  }

  static String slashMonthAndDay(DateTime dateTime) {
    return DateFormat('MM/dd').format(dateTime);
  }

  /// Diary のドキュメント ID (`Diary_yyyyMMdd`) に使う文字列を返す。
  /// 表示用ではなく Firestore のドキュメント ID のため、表示言語に合わせない。
  /// locale によって数字の字形が変わる (fa・mr 等) ため、ここを変えると既存の日記のドキュメント ID と一致しなくなる
  static String diaryIdentifier(DateTime dateTime) {
    return DateFormat('yyyyMMdd', Platform.localeName).format(dateTime);
  }

  // 12:20
  static String hourAndMinute(DateTime dateTime) {
    final format = NumberFormat('00');
    return '${format.format(dateTime.hour)}:${format.format(dateTime.minute)}';
  }

  // 12:20:30
  static String clock(int hour, minute, second) {
    final format = NumberFormat('00');
    return '${format.format(hour)}:${format.format(minute)}:${format.format(second)}';
  }

  // 月火水木金土日
  static String shortWeekday(DateTime dateTime) {
    return DateFormat.E().format(dateTime);
  }

  // [日月火水木金土]
  static List<String> shortWeekdays() {
    return DateFormat.E().dateSymbols.SHORTWEEKDAYS;
  }
}
