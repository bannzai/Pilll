#!/usr/bin/env bash
# translation-screenshots.yml の端末の指定 (入力 devices) のテスト。
# - translation-screenshots-simulator.sh を偽の xcrun で実行し、使う・作る Simulator を確かめる
# - workflow の YAML から step の run を取り出して実行し、端末の一覧の分割と png の置き場所を確かめる
#
# 使い方: test-translation-screenshots.sh
# 必要なコマンド: bash・yq (mikefarah/yq v4)・jq
# exit code: 0 は全件成功、1 は 1 件以上失敗、2 は前提のコマンドが無い
set -u

github_dir="$(cd "$(dirname "$0")/../.." && pwd)"
simulator_script="$github_dir/scripts/translation-screenshots-simulator.sh"
workflow="$github_dir/workflows/translation-screenshots.yml"

for command in yq jq; do
  if ! command -v "$command" > /dev/null 2>&1; then
    echo "前提エラー: $command がありません" >&2
    exit 2
  fi
done

work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT

failures=0
# 期待値と実際の値を比べ、違えば失敗の件数 (failures) を 1 増やす。引数: 確認の説明、期待値、実際の値
expect() {
  if [ "$2" = "$3" ]; then
    echo "PASS: $1"
  else
    echo "FAIL: $1 (期待: $2 / 実際: $3)" >&2
    failures=$((failures + 1))
  fi
}

# xcrun の偽物。simctl list は用意した JSON を返し、simctl create は引数を記録して FAKE_CREATE_EXIT で終わる
mkdir -p "$work_dir/bin"
cat > "$work_dir/bin/xcrun" << 'FAKE_XCRUN'
#!/usr/bin/env bash
case "$2 $3" in
  "list devices") cat "$FAKE_DIR/devices.json" ;;
  "list runtimes") cat "$FAKE_DIR/runtimes.json" ;;
  create*)
    printf '%s|%s|%s\n' "$3" "$4" "$5" >> "$FAKE_DIR/create.log"
    [ "$FAKE_CREATE_EXIT" = 0 ] && echo "UDID-CREATED"
    exit "$FAKE_CREATE_EXIT"
    ;;
  *) echo "想定外の呼び出し: $*" >&2; exit 99 ;;
esac
FAKE_XCRUN
chmod +x "$work_dir/bin/xcrun"

cat > "$work_dir/devices.json" << 'JSON'
{"devices": {
  "iOS-26-9": [{"name": "iPhone 17 Pro", "udid": "UDID-17-PRO"}, {"name": "iPhone 17", "udid": "UDID-17"}],
  "iOS-27-1": []
}}
JSON
# 27.1 は SE に対応しない。26.10 は文字列の比較だと 26.9 より古い扱いになる。26.11 は使えない runtime。
# SE に対応する使える runtime の中で一番新しい 26.10 は、並びの先頭や末尾を選ぶ実装が通らないように間に置く
cat > "$work_dir/runtimes.json" << 'JSON'
{"runtimes": [
  {"identifier": "iOS-26-9", "version": "26.9", "isAvailable": true, "supportedDeviceTypes": [{"name": "iPhone SE (3rd generation)", "identifier": "type-SE-3"}]},
  {"identifier": "iOS-26-10", "version": "26.10", "isAvailable": true, "supportedDeviceTypes": [{"name": "iPhone SE (3rd generation)", "identifier": "type-SE-3"}]},
  {"identifier": "iOS-26-11", "version": "26.11", "isAvailable": false, "supportedDeviceTypes": [{"name": "iPhone SE (3rd generation)", "identifier": "type-SE-3"}]},
  {"identifier": "iOS-26-8", "version": "26.8", "isAvailable": true, "supportedDeviceTypes": [{"name": "iPhone SE (3rd generation)", "identifier": "type-SE-3"}]},
  {"identifier": "iOS-27-1", "version": "27.1", "isAvailable": true, "supportedDeviceTypes": [{"name": "iPhone Duo", "identifier": "type-Duo"}]},
  {"identifier": "iOS-27-2", "version": "27.2", "isAvailable": true}
]}
JSON

# 端末の名前を渡して simulator_script を実行し、「exit code|標準出力|simctl create の引数」を標準出力に出す。
# 引数: simctl create の exit code、以降は simulator_script に渡す引数
run_simulator_script() {
  local status=0
  : > "$work_dir/create.log"
  PATH="$work_dir/bin:$PATH" FAKE_DIR="$work_dir" FAKE_CREATE_EXIT="$1" \
    bash "$simulator_script" "${@:2}" > "$work_dir/stdout.log" 2> /dev/null || status=$?
  printf '%s|%s|%s' "$status" "$(cat "$work_dir/stdout.log")" "$(cat "$work_dir/create.log")"
}

expect "ある端末は作らずに使う (前方一致の別の端末を選ばない)" \
  "0|UDID-17|" "$(run_simulator_script 0 "iPhone 17")"
expect "無い端末は、対応する使える runtime の中で一番新しいもので作る" \
  "0|UDID-CREATED|iPhone SE (3rd generation)|type-SE-3|iOS-26-10" "$(run_simulator_script 0 "iPhone SE (3rd generation)")"
expect "simctl create が失敗したら失敗する" \
  "1||iPhone SE (3rd generation)|type-SE-3|iOS-26-10" "$(run_simulator_script 1 "iPhone SE (3rd generation)")"
expect "どの runtime にも無い端末は作らずに失敗する" \
  "1||" "$(run_simulator_script 0 "iPhone 0")"
expect "空の名前は引数の誤り" "2||" "$(run_simulator_script 0 "")"
expect "引数なしは引数の誤り" "2||" "$(run_simulator_script 0)"
expect "引用符を忘れて 2 つに分かれた名前は引数の誤り" "2||" "$(run_simulator_script 0 "iPhone" "17")"

# workflow の step の run をファイルに取り出す。引数: job の ID、step の名前、書き出すファイル
extract_run() {
  JOB="$1" STEP="$2" yq '.jobs[strenv(JOB)].steps[] | select(.name == strenv(STEP)) | .run' "$workflow" > "$3"
  [ -s "$3" ] || { echo "FAIL: $1 に「$2」の run が無い" >&2; exit 1; }
}

extract_run build "Split devices" "$work_dir/split.sh"
# 入力 devices を渡して端末の分割の step を実行し、GITHUB_OUTPUT に書かれた行を標準出力に出す
split_devices() {
  : > "$work_dir/output"
  INPUT_DEVICES="$1" GITHUB_OUTPUT="$work_dir/output" bash -e "$work_dir/split.sh" > /dev/null
  cat "$work_dir/output"
}
expect "devices が空なら端末の指定なしの 1 件" 'devices=[""]' "$(split_devices "")"
expect "区切りだけの devices も端末の指定なし" 'devices=[""]' "$(split_devices " , ")"
expect "1 台" 'devices=["iPhone 17"]' "$(split_devices "iPhone 17")"
expect "名前の中の空白・括弧を残し、前後の空白・空の要素・重複を除く" \
  'devices=["iPhone 17","iPhone SE (3rd generation)"]' \
  "$(split_devices "iPhone SE (3rd generation), iPhone 17,,iPhone 17")"

extract_run capture "Put screenshots under device name" "$work_dir/move.sh"
# 撮影した png を 1 枚置いて置き場所の step を実行し、artifacts の中のファイルを標準出力に出す。引数: 端末の名前
put_screenshots() {
  local artifacts
  artifacts="$(mktemp -d "$work_dir/repo.XXXXXX")/scripts/translation_screenshots/artifacts"
  mkdir -p "$artifacts/record"
  touch "$artifacts/record/ja.png"
  (cd "$artifacts/../../.." && DEVICE="$1" bash -e "$work_dir/move.sh")
  (cd "$artifacts" && find . -type f)
}
expect "png を <端末の名前>/<画面>/<言語>.png に置く" \
  "./iPhone SE (3rd generation)/record/ja.png" "$(put_screenshots "iPhone SE (3rd generation)")"
expect "端末を渡さない時は png を移さない" "./record/ja.png" "$(put_screenshots "")"
expect "撮影が失敗しても、撮れた png を端末の名前の下に置く" "\${{ !cancelled() }}" \
  "$(yq '.jobs.capture.steps[] | select(.name == "Put screenshots under device name") | .if' "$workflow")"
expect "同時に動く撮影の job は 4 まで" "4" "$(yq '.jobs.capture.strategy["max-parallel"]' "$workflow")"
expect "端末を渡さない時は iPhone 17 で撮る" "\${{ matrix.device || 'iPhone 17' }}" \
  "$(yq '.jobs.capture.steps[] | select(.id == "sim") | .env.DEVICE' "$workflow")"

if [ "$failures" -ne 0 ]; then
  echo "$failures 件失敗" >&2
  exit 1
fi
echo "全件成功"
