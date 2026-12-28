#!/bin/bash
# DB への書き込みのシナリオ (integration_test/db_scenario_test.dart) を、この実行のためだけに作った iOS Simulator で流す。
# 使い捨ての Simulator にするのは、ほかの作業でログイン済みの Simulator のユーザーに触れないため。
#
# 使い方: make db-scenario
# 環境変数: DEVICE_TYPE  Simulator の機種 (既定 "iPhone 17"。Maestro の E2E の workflow と同じ機種)
# 終了コード: シナリオの成否 (flutter test の終了コード)。前提の不足は 1
set -euo pipefail

cd "$(dirname "$0")/.."

for file in ios/Firebase/GoogleService-Info.plist environment/dev.json lib/secret/secret.dart; do
  if [ ! -s "$file" ]; then
    echo "Error: ${file} が無いか空です。dev の値を環境変数に入れて make secret を実行してください" >&2
    exit 1
  fi
done

simulator_udid="$(xcrun simctl create "pilll-db-scenario-$$" "${DEVICE_TYPE:-iPhone 17}")"
trap 'xcrun simctl shutdown "$simulator_udid" >/dev/null 2>&1 || true; xcrun simctl delete "$simulator_udid"' EXIT

SECONDS=0
xcrun simctl boot "$simulator_udid"
xcrun simctl bootstatus "$simulator_udid" -b
echo "[DB_SCENARIO] Simulator の起動: ${SECONDS}s"

SECONDS=0
status=0
flutter test integration_test/db_scenario_test.dart \
  --dart-define-from-file=environment/dev.json \
  -d "$simulator_udid" || status=$?
echo "[DB_SCENARIO] ビルドとシナリオの実行: ${SECONDS}s (exit ${status})"
exit "$status"
