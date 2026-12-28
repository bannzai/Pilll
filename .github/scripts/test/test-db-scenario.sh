#!/usr/bin/env bash
# scripts/db-scenario.sh を、偽の xcrun・flutter と作業用のディレクトリで実行し、
# 前提の不足で止まること・Simulator の後片付け・終了コードの受け渡しを確かめるテスト。Simulator も Firebase も使わない。
#
# 使い方: test-db-scenario.sh [スクリプトのパス]
#   パスを省くとリポジトリの scripts/db-scenario.sh を使う。壊した版を渡すと、このテストが落ちることを確かめられる。
# exit code: 0 は全件成功、1 は 1 件以上失敗
set -u

target="${1:-$(cd "$(dirname "$0")" && pwd)/../../../scripts/db-scenario.sh}"
work_dir="$(mktemp -d)"

mkdir -p "$work_dir/bin"
# xcrun の偽物。引数を記録し、FAKE_FAILING_SIMCTL と同じサブコマンドだけ失敗する。create は udid を返す
cat > "$work_dir/bin/xcrun" << 'FAKE_XCRUN'
#!/usr/bin/env bash
echo "xcrun $*" >> "$FAKE_LOG"
if [ "$2" = "$FAKE_FAILING_SIMCTL" ]; then exit 9; fi
if [ "$2" = "create" ]; then echo "FAKE-UDID"; fi
FAKE_XCRUN
# flutter の偽物。引数を記録し、FAKE_FLUTTER_STATUS で終わる
cat > "$work_dir/bin/flutter" << 'FAKE_FLUTTER'
#!/usr/bin/env bash
echo "flutter $*" >> "$FAKE_LOG"
exit "$FAKE_FLUTTER_STATUS"
FAKE_FLUTTER
chmod +x "$work_dir/bin/xcrun" "$work_dir/bin/flutter"

required_files="ios/Firebase/GoogleService-Info.plist environment/dev.json lib/secret/secret.dart"

failures=0
# 失敗した確認の内容を標準エラーに出し、失敗の件数 (failures) を 1 増やす。引数: 失敗の説明
fail() {
  echo "FAIL: $1" >&2
  failures=$((failures + 1))
}

case_dir=""
case_count=0
# 1 ケース分の新しいディレクトリ (case_dir) に、スクリプトと 1 バイトずつの前提のファイルを置く。引数: 置かないファイル (無ければ空)
prepare_case() {
  local file
  case_count=$((case_count + 1))
  case_dir="$work_dir/case-$case_count"
  mkdir -p "$case_dir/scripts"
  cp "$target" "$case_dir/scripts/db-scenario.sh"
  : > "$case_dir/calls.log"
  for file in $required_files; do
    mkdir -p "$case_dir/$(dirname "$file")"
    [ "$file" = "$1" ] || printf 'x' > "$case_dir/$file"
  done
}

# スクリプトを実行し、終了コードを actual_status に入れる。引数: 失敗させる simctl のサブコマンド (無ければ空)、flutter の終了コード、DEVICE_TYPE
run_script() {
  PATH="$work_dir/bin:$PATH" FAKE_LOG="$case_dir/calls.log" FAKE_FAILING_SIMCTL="$1" FAKE_FLUTTER_STATUS="$2" DEVICE_TYPE="$3" \
    bash "$case_dir/scripts/db-scenario.sh" > "$case_dir/stdout.log" 2> "$case_dir/stderr.log"
  actual_status=$?
}

# 終了コードを確かめる。引数: 説明、期待する終了コード
expect_status() {
  [ "$actual_status" = "$2" ] || fail "$1: exit $actual_status (期待 $2)"
}

# 呼び出しの記録に、文字列を含む行があることを確かめる。引数: 説明、文字列
expect_call() {
  grep -qF -- "$2" "$case_dir/calls.log" || fail "$1: 「$2」が呼ばれていない"
}

# 呼び出しの記録に、文字列を含む行が無いことを確かめる。引数: 説明、文字列
expect_no_call() {
  if grep -qF -- "$2" "$case_dir/calls.log"; then fail "$1: 「$2」が呼ばれた"; fi
}

# 前提の不足で、何も呼ばずに止まったことを確かめる。引数: 説明、不足しているファイル
expect_stopped_by_missing_file() {
  expect_status "$1" 1
  grep -qF "$2" "$case_dir/stderr.log" || fail "$1: エラーにファイル名が無い"
  [ ! -s "$case_dir/calls.log" ] || fail "$1: Simulator か flutter が呼ばれた"
}

for file in $required_files; do
  prepare_case "$file"
  run_script "" 0 ""
  expect_stopped_by_missing_file "$file が無い" "$file"

  prepare_case ""
  : > "$case_dir/$file"
  run_script "" 0 ""
  expect_stopped_by_missing_file "$file が空" "$file"
done

prepare_case ""
run_script "" 0 ""
expect_status "成功" 0
expect_call "機種の既定" "iPhone 17"
diff - <(grep -v 'simctl create' "$case_dir/calls.log") >&2 << 'EXPECTED_CALLS' || fail "成功: 呼び出しの内容か順序が違う"
xcrun simctl boot FAKE-UDID
xcrun simctl bootstatus FAKE-UDID -b
flutter test integration_test/db_scenario_test.dart --dart-define-from-file=environment/dev.json -d FAKE-UDID
xcrun simctl shutdown FAKE-UDID
xcrun simctl delete FAKE-UDID
EXPECTED_CALLS

prepare_case ""
run_script "" 0 "iPhone 16"
expect_call "機種の指定" "iPhone 16"
expect_no_call "機種の指定" "iPhone 17"

prepare_case ""
run_script "" 7 ""
expect_status "シナリオの失敗" 7
expect_call "シナリオの失敗" "simctl delete FAKE-UDID"

prepare_case ""
run_script "boot" 0 ""
expect_status "起動の失敗" 9
expect_no_call "起動の失敗" "flutter"
expect_call "起動の失敗" "simctl delete FAKE-UDID"

prepare_case ""
run_script "shutdown" 0 ""
expect_status "停止の失敗" 0
expect_call "停止の失敗" "simctl delete FAKE-UDID"

prepare_case ""
run_script "create" 0 ""
expect_status "作成の失敗" 9
expect_no_call "作成の失敗" "flutter"
expect_no_call "作成の失敗" "simctl delete"

if [ "$failures" -gt 0 ]; then
  echo "$failures 件失敗" >&2
  exit 1
fi
echo "$case_count 件すべて成功"
