import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/features/app_lock/app_lock_pop_route_blocker.dart';
import 'package:pilll/features/app_lock/app_lock_resolver.dart';
import 'package:pilll/features/localizations/resolver.dart';
import 'package:pilll/features/maintenance/maintenance_resolver.dart';
import 'package:pilll/features/root/page.dart';
import 'package:pilll/provider/typed_shared_preferences.dart';
import 'package:pilll/utils/environment.dart';
import 'package:pilll/utils/shared_preference/keys.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:pilll/l10n/app_localizations.dart';

final navigatorKey = GlobalKey<NavigatorState>();

/// アプリ全体のテーマ。snapshot テスト (test/snapshot/) も同じ値で画面を描くために公開する。
final appThemeData = ThemeData(
  useMaterial3: false,
  appBarTheme: const AppBarTheme(
    systemOverlayStyle: SystemUiOverlayStyle.dark,
    centerTitle: true,
    backgroundColor: AppColors.white,
    elevation: 3,
    foregroundColor: TextColor.main,
  ),
  textSelectionTheme: const TextSelectionThemeData(
    cursorColor: AppColors.secondary,
  ),
  primaryColor: AppColors.secondary,
  visualDensity: VisualDensity.adaptivePlatformDensity,
  cupertinoOverrideTheme: const NoDefaultCupertinoThemeData(
    textTheme: CupertinoTextThemeData(
      textStyle: TextStyle(
        fontFamily: FontFamily.number,
        fontWeight: FontWeight.w500,
        fontSize: 24,
      ),
    ),
  ),
  buttonTheme: const ButtonThemeData(
    buttonColor: AppColors.primary,
    disabledColor: AppColors.disable,
    textTheme: ButtonTextTheme.primary,
    colorScheme: ColorScheme.light(
      primary: AppColors.secondary,
      secondary: AppColors.accent,
    ),
  ),
  datePickerTheme: const DatePickerThemeData(
    backgroundColor: Colors.white,
    headerBackgroundColor: AppColors.primary,
  ),
  switchTheme: SwitchThemeData(
    thumbColor: WidgetStateProperty.resolveWith<Color?>((
      Set<WidgetState> states,
    ) {
      if (states.contains(WidgetState.disabled)) {
        return null;
      }
      if (states.contains(WidgetState.selected)) {
        return AppColors.secondary;
      }
      return null;
    }),
    trackColor: WidgetStateProperty.resolveWith<Color?>((
      Set<WidgetState> states,
    ) {
      if (states.contains(WidgetState.disabled)) {
        return null;
      }
      if (states.contains(WidgetState.selected)) {
        return AppColors.secondary;
      }
      return null;
    }),
  ),
  radioTheme: RadioThemeData(
    fillColor: WidgetStateProperty.resolveWith<Color?>((
      Set<WidgetState> states,
    ) {
      if (states.contains(WidgetState.disabled)) {
        return null;
      }
      if (states.contains(WidgetState.selected)) {
        return AppColors.secondary;
      }

      return null;
    }),
  ),
  checkboxTheme: CheckboxThemeData(
    fillColor: WidgetStateProperty.resolveWith<Color?>((
      Set<WidgetState> states,
    ) {
      if (states.contains(WidgetState.disabled)) {
        return null;
      }
      if (states.contains(WidgetState.selected)) {
        return AppColors.secondary;
      }
      return null;
    }),
  ),
);

/// MaterialApp の builder に渡す、アプリの一番上のメンテナンス中の判定。
/// 起動時に 1 回だけ状態を読み、メンテナンス中ならメンテナンス中の画面だけを出して、本来の画面 (Navigator) を作らない。
/// [client] は状態の取得に使う HTTP のクライアントで、テストで差し替える
Widget maintenanceResolverBuilder(BuildContext context, Widget? child, {http.Client? client}) {
  return MaintenanceResolver(
    stateURL: Uri.parse(Environment.maintenanceStateURL),
    defaultMessage: AppLocalizations.of(context)!.maintenanceDefaultMessage,
    // コールバックで渡すのは、雛形 (castle の service-maintenance-setup skill) がテストで URL を開く処理を差し替えるため
    onOpenURL: (url) async {
      analytics.logEvent(name: 'maintenance_button_tapped', parameters: {'url': url.toString()});
      try {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } catch (error) {
        // 開けない時もメンテナンス中の画面のまま残すため、未処理の例外にせず記録だけする
        debugPrint(error.toString());
      }
    },
    client: client,
    child: child!,
  );
}

class App extends HookConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 今ロックしているかどうか。設定を ON にした直後は使っている本人なのでロックせず、次に後ろに回った時から [AppLockResolver] がロックする
    final isLocked = useState(ref.watch(boolSharedPreferencesProvider(BoolKey.isAppLockEnabled)).value == true);

    return AppLockPopRouteBlocker(
      isLocked: isLocked,
      child: MaterialApp(
        navigatorKey: navigatorKey,
        navigatorObservers: [
          FirebaseAnalyticsObserver(analytics: firebaseAnalytics),
        ],
        theme: appThemeData,
        builder: (context, child) => AppLockResolver(
          isLocked: isLocked,
          child: maintenanceResolverBuilder(context, child),
        ),
        home: const ProviderScope(child: RootPage()),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: appSupportedLocales,
      ),
    );
  }
}
