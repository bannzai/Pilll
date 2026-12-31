# lifetime_offer

利用開始から1年ごと、年会費の更新が近づく約1ヶ月前の時期に、割引版の買い切り(lifetime)プランを期間限定で訴求するオファー機能。

## 役割

- 月額・年額を払い続けてきたユーザーの、買い切りプランへの乗り換え(CV)を狙う
- 表示対象は課金・非課金を問わず全ユーザー。ただし買い切り購入済みユーザーは除外
- 買い切りはiOSのみ実装のため、Androidでは表示されない（`lifetimeDiscountPackageProvider` がnullになるため表示条件で弾かれる）
- 365日周期（うるう年による1日程度のずれは許容）で毎年同じ時期に表示される。周期ごとに、オファーが初めて画面に表示された時刻から `lifetimeOfferDurationHours`（既定24時間）の表示期限があり、期限を過ぎるとバー・モーダルとも自動で非表示になる
- 運営が特定の利用者に RevenueCat の `LifetimeOffer` entitlement を期限付きで付与すると、その利用者には周期と表示期限によらず、付与の期限までお知らせバーとオファー画面が出る（下の「運営が特定の利用者にオファーを出す」）

## 構成

- `provider.dart`
  - `shouldShowLifetimeOfferProvider`: 表示条件。Remote Configの `lifetimeOfferEnabled` と、365日周期に換算した利用日数（`usageDays % 365`）が `lifetimeOfferUserCreationDaysSince < n < lifetimeOfferUserCreationDaysUntil`（排他境界、既定 335 < n < 355）で判定する。上限は1年の年会費更新と重なる課金トラブルを避けるため、更新直前を除外する意図で設定されている。加えてその周期の表示期限（`isOverLifetimeOfferDeadlineProvider`）を過ぎたら非表示になる
  - `lifetimeOfferUsageDaysProvider`: `firebaseAuthUser.metadata.creationTime` からの経過日数
  - `lifetimeOfferCycleProvider`: 周期番号（利用開始からの経過年数, 0始まり）。初回表示時刻・モーダル表示済みフラグのキーに使う
  - `lifetimeOfferDeadlineProvider`: その周期の初回表示時刻（`lifetimeOfferFirstDisplayedDateTimeKey`）+ `lifetimeOfferDurationHours` 時間の表示期限。周期が変わると新しい表示期限が始まる。その周期で初回表示前はnull
  - `lifetimeOfferRemainingDurationProvider`: 表示期限までの残り時間。`tickProvider` により毎秒更新されるため、カウントダウン表示するWidget内でのみwatchする
  - `setLifetimeOfferFirstDisplayedDateTimeIfAbsent`: その周期の初回表示時刻のset-if-absent永続化。バー・モーダルどちらが先に表示されても同じ起点になる
  - `isLifetimeOfferGrantedProvider`: 運営が付与した `LifetimeOffer` entitlement の期限内か。期限内は表示期限（`lifetimeOfferDeadlineProvider`）を付与の期限にし、月額300円オファーではなく買い切りを出し、その周期の初回表示時刻と起動時自動モーダルの表示済みフラグを消費しない。期限の取得中は `isMonthly300OfferProvider` が null を返し、表示条件を判定しない（取得の完了前に通常の表示条件でオファーを出して、付与した利用者の初回表示時刻と表示済みフラグを消費しないため）
- `page.dart`: オファー画面。割引版買い切り（Discount offering）の価格と通常価格・割引率、利用日数、残り時間カウントダウン、月額・年額課金中ユーザーへの解約誘導文言を表示する

## 導線

1. お知らせバー常設: `lib/features/record/components/announcement_bar/components/lifetime_offer.dart`。残り時間を毎秒カウントダウン表示し、表示期限を過ぎると自動で消える（閉じるボタンはない）。非プレミアム・非トライアル側の分岐では純広告（`PilllAdsAnnouncementBar`）の配信中はそちらが優先される（意図した優先順位）。運営の付与の期限内の順序は、下の「運営が特定の利用者にオファーを出す」に書く
2. 起動時自動モーダル: `lib/features/root/resolver/show_lifetime_offer_on_app_launch.dart`。周期番号付きキー（`lifetimeOfferAutoModalShownKey`）で周期ごとに1回のみ。起動時ペイウォール（`ShowPaywallOnAppLaunch`）と同一起動で重ならないよう制御する

## 運営が特定の利用者にオファーを出す

期限で消えた後に問い合わせてきた利用者などに、アプリのリリース無しでオファーを出し直すための手段。

```sh
# 前提: rc (RevenueCat CLI) にログイン済み (rc auth login)
# project ID は rc projects list で確かめる (本番は Pilll、開発は Pilll-dev)
scripts/grant_lifetime_offer.sh <本番の project ID> <Firebase Auth の uid> 2026-12-20T23:59:59+09:00
```

- 付与は秘密のAPIキーが要るRevenueCatのAPIでしか行えず、アプリ（公開SDKキー）からは付与できないため、利用者が自分で期限を書くことはできない
- 期限を過ぎると通常の周期の表示条件に戻る。バーは自動で消える（通常のオファーの表示期間内の利用者には、通常のオファーのバーに切り替わり、その時から通常の表示期限が始まる）。付与の期限内に開いていたオファー画面は、購入ボタンが無効になり「このオファーは終了しました」を表示する
- 付与の期限内でも、Remote Config の `lifetimeOfferEnabled` が無効・買い切り購入済み・Discount offering の lifetime package が無い（Android）時は出ない
- 付与の期限内は、非プレミアムの利用者には、記録画面のお知らせバーで、トライアル中もトライアル後も、トライアルの案内（`PremiumTrialLimitAnnouncementBar` など）・トライアル終了後の割引の期限表示（`DiscountPriceDeadline`）・ピルシート終了（`EndedPillSheet`）・純広告（`PilllAdsAnnouncementBar`）より先に出す（owner の決定: https://github.com/bannzai/Pilll/issues/2259#issuecomment-7894973784 ）。起動時の自動モーダルは出さないため、ほかのバーに隠れると利用者がオファー画面に進めない
- 起動時自動モーダルは出ない（その周期の表示済みフラグを消費しないため）。起動中に付与の期限を過ぎた時も、開いているオファー画面に重ならないよう、その起動では出さない。利用者にはお知らせバーから開いてもらう
- 同じ利用者に期限の差が2時間以内の付与を重ねても、RevenueCat は重複として無視する（出典: https://www.revenuecat.com/docs/api-v2 の grant_entitlement）。期限を延ばす時は2時間より後の期限で実行し直す
- 早く終える時は `rc customers revoke <uid> LifetimeOffer --project-id <本番の project ID>` で付与を取り消す（コマンドの出典: https://www.revenuecat.com/docs/tools/cli/commands ）。有効な付与がすべて直ちに消える（出典: https://www.revenuecat.com/docs/dashboard-and-metrics/customer-profile の「Revoking removes all active promotional grants for that entitlement immediately」）。このコマンドの実行は未検証のため、実行後に RevenueCat の画面で付与が消えたことを確かめる
- 取り消すと、RevenueCat は webhook で `CANCELLATION` を送る（出典: 同じページの Event Types の「Had their granted Entitlement removed」。受信は未計測）。PilllBackend の webhookRevenueCatEvent は、付与の取り消しかどうかを見分けずに、利用者へ「サブスクリプションがキャンセルされました」のプッシュ通知を送る（https://github.com/bannzai/PilllBackend/blob/1429aa8dab96a1b23e16423890a61a077c91d43e/functions/src/functions/webhookRevenueCatEvent/function.ts#L174 ）。通知を避けたい時は、取り消さずに期限が過ぎるのを待つ。期限切れで届くのは `EXPIRATION`（2026-12-19〜30 の Pilll-dev の webhook の受信ログで、LifetimeOffer の期限切れ6件がすべてこの種類）で、同じ function.ts の `default` の分岐に入り、プッシュ通知を送らない（https://github.com/bannzai/PilllBackend/blob/1429aa8dab96a1b23e16423890a61a077c91d43e/functions/src/functions/webhookRevenueCatEvent/function.ts#L254 ）
- 付与のたびに RevenueCat の webhook が `NON_RENEWING_PURCHASE`（store は PROMOTIONAL）を送り、PilllBackend の webhookRevenueCatEvent がエラーログ「unexpected events for NON_RENEWING_PURCHASE」を1件出す（https://github.com/bannzai/PilllBackend/blob/1429aa8dab96a1b23e16423890a61a077c91d43e/functions/src/functions/webhookRevenueCatEvent/function.ts#L129 ）。isPremium は Premium entitlement が有効かどうかだけで決まり、LifetimeOffer の付与では変わらない（https://github.com/bannzai/PilllBackend/blob/1429aa8dab96a1b23e16423890a61a077c91d43e/functions/src/functions/syncRevenueCat/syncRevenueCat.ts ）。イベントの種類と store は、2026-12-16〜30 の Pilll-dev の webhook の受信ログで確かめた
- 付与と取り消しは、起動中のアプリにすぐには反映されず、直後の1回目の起動でも反映されないことがある。アプリは付与の期限を `Purchases.getCustomerInfo()` で読み、SDK は端末にキャッシュがあれば古くてもそれを返して裏で取り直すため（出典: https://www.revenuecat.com/docs/test-and-launch/debugging/caching の `cachedOrFetched (default)`、https://github.com/RevenueCat/purchases-ios/blob/5.85.0/Sources/Identity/CustomerInfoManager.swift#L158 ）。利用者には「アプリを開いて少し待ち、終了してからもう一度開いてください」と案内する

## 開発者オプション

設定タブ（非production限定）の「買い切りオファー Paywall」から、解約誘導文言あり/なしの2パターンをProviderScopeのoverrideで確認できる（`lib/features/settings/components/rows/lifetime_offer_paywall_row.dart`）。

## 関連する外部設定

- RevenueCat: `Discount` offeringのlifetime package（割引価格）と `Premium3` offeringのlifetime package（通常価格）。運営が付与する `LifetimeOffer` entitlement（商品は紐付けない）
- Firebase Remote Config: `lifetimeOfferEnabled` / `lifetimeOfferUserCreationDaysSince` / `lifetimeOfferUserCreationDaysUntil` / `lifetimeOfferDurationHours`
