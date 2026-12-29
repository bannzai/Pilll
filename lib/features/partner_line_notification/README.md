# partner_line_notification

ピルを飲み忘れた日に、ユーザーのパートナーの LINE へお知らせを送る機能の設定画面。プレミアムとトライアル中のユーザーが使える。

## 役割

- ユーザーが選んだ時刻になっても今日の服用が記録されていない時に、ユーザーが書いた文面をパートナーの LINE へ 1 日 1 通送る
- パートナーはアプリを入れず、LINE で Pilll の公式アカウントに連携コードを送るだけで受け取れる
- 送るかどうかの判定と送信はサーバー (bannzai/PilllBackend の `schedulePartnerLineNotification`) が行う。アプリは設定と連携の操作だけを持つ

## 構成

- `page.dart`: 設定画面。知らせる時刻・文面の編集、パートナーの招待、連携の解除
- `components/partner_notification_time_row.dart`: 知らせる時刻の行。未保存の時は `Setting.defaultPartnerNotificationTime` を表示する
- `components/partner_notification_message_text_field.dart`: 文面の入力欄
- `lib/provider/partner_line_link.dart`: 連携の状態の取得、招待のリンクの発行、連携の解除。どれも Cloud Functions を呼ぶ
- `lib/features/settings/components/rows/partner_line_notification.dart`: 設定タブの入口の行

## データ

- 知らせる時刻と文面は `Setting.partnerNotificationTime` と `Setting.partnerNotificationMessage` に保存する。サーバーは両方が保存されているユーザーにだけ送るため、招待の操作の時に画面に見えている値を保存する
- 連携 (ユーザーとパートナーの LINE の対応) と招待のコードは Cloud Functions だけが読み書きし、アプリは Firestore から直接読まない。アプリが知るのは連携した日時だけ

## 連携の流れ

1. ユーザーが「パートナーを招待する」を押すと、30 分で無効になる招待のリンクを共有シートで送れる
2. パートナーがリンクを開くと、連携コードの文が入力済みの状態で LINE の公式アカウントのトークが開く。そのまま送信すると連携される
3. 連携はパートナー側の操作で変わるため、ユーザーは「連携の状態を更新する」で読み込み直す
4. ユーザーは「連携をやめる」で、パートナーは公式アカウントのブロックで連携を解除できる
