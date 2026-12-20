#!/usr/bin/env bash
# flutter-deploy.yml の iOS・Android の「Slack に配布結果を通知」step の inline `run` を、workflow の YAML から
# 取り出して実行し、配布の結果ごとに Slack へ投稿するか・何を投稿するかを確かめるテスト。
# run の外にある step の `if`・`continue-on-error`・`shell`・`env` の式も、期待する値と一致するかを確かめる。
#
# step の `run` は別ファイルのスクリプトに切り出していない。`if: always()` の step が checkout 済みの作業ツリーに
# 頼ると、checkout より前で落ちた job が失敗を通知できなくなるため。そのため、このテストは YAML の `run` そのものを実行する。
#
# 使い方: test-flutter-deploy-slack-notify.sh [workflow のパス]
#   workflow のパスを省くとリポジトリの .github/workflows/flutter-deploy.yml を読む。
#   別のパスを渡すと、変更前の版や壊した版にこのテストを当てられる。
# 必要なコマンド: bash・yq (mikefarah/yq v4)・jq
# exit code: 0 は全件成功、1 は 1 件以上失敗 (job に通知の step の run が無い・run が `${{ }}` の式を含む時を含む)、
#   2 は前提 (コマンド・workflow のファイル・workflow の env の SLACK_NOTIFY_CHANNEL) が揃わない
set -u

workflow="${1:-$(cd "$(dirname "$0")" && pwd)/../../workflows/flutter-deploy.yml}"
step_name="Slack に配布結果を通知"

for command in yq jq; do
  if ! command -v "$command" > /dev/null 2>&1; then
    echo "前提エラー: $command がありません" >&2
    exit 2
  fi
done
if [ ! -f "$workflow" ]; then
  echo "前提エラー: workflow がありません: $workflow" >&2
  exit 2
fi

channel="$(yq '.env.SLACK_NOTIFY_CHANNEL' "$workflow")"
if [ -z "$channel" ] || [ "$channel" = "null" ]; then
  echo "前提エラー: workflow の env に SLACK_NOTIFY_CHANNEL がありません" >&2
  exit 2
fi

work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT

# curl の偽物。呼ばれた回数と stdin (chat.postMessage に送る JSON) を記録し、FAKE_SLACK_RESPONSE を返す
mkdir -p "$work_dir/bin"
cat > "$work_dir/bin/curl" << 'FAKE_CURL'
#!/usr/bin/env bash
# 本文 (jq -n が複数行に整形した JSON) を 1 行にまとめ、1 回の呼び出しを 1 行として記録する
tr -d '\n' >> "$FAKE_CURL_LOG"
echo >> "$FAKE_CURL_LOG"
printf '%s\n' "$FAKE_SLACK_RESPONSE"
FAKE_CURL
chmod +x "$work_dir/bin/curl"

failures=0
# 失敗した確認の内容を標準エラーに出し、失敗の件数 (failures) を 1 増やす。引数: 失敗の説明
fail() {
  echo "FAIL: $1" >&2
  failures=$((failures + 1))
}

# 1 つの step の run を、GitHub Actions の既定の shell (shell を指定しない step は `bash -e {0}`) で実行する。
# 出力: $work_dir/curl.log (curl に渡った JSON を 1 行ずつ)、戻り値は run の exit code
run_step() {
  local run_file="$1" token="$2" job_status="$3" response="$4"
  : > "$work_dir/curl.log"
  PATH="$work_dir/bin:$PATH" \
    FAKE_CURL_LOG="$work_dir/curl.log" \
    FAKE_SLACK_RESPONSE="$response" \
    SLACK_BOT_TOKEN="$token" \
    SLACK_NOTIFY_CHANNEL="$channel" \
    JOB_STATUS="$job_status" \
    FLAVOR="prod" \
    RUN_URL="https://github.com/bannzai/Pilll/actions/runs/1" \
    bash -e "$run_file" > "$work_dir/stdout.log" 2> "$work_dir/stderr.log"
}

# 直前の run_step で偽の curl が呼ばれた回数を標準出力に出す
curl_calls() {
  wc -l < "$work_dir/curl.log" | tr -d ' '
}

# 1 つの job の通知の step を、配布の結果・トークン・Slack の応答の組み合わせごとに実行して確かめる。
# 引数: job の ID (jobs 配下のキー)、投稿の文に入るプラットフォーム名。失敗は fail で数える
check_job() {
  local job="$1" platform="$2"
  local run_file="$work_dir/$job-run.sh"
  yq ".jobs.$job.steps[] | select(.name == \"$step_name\") | .run" "$workflow" > "$run_file"
  if [ ! -s "$run_file" ] || [ "$(cat "$run_file")" = "null" ]; then
    fail "$job: 「$step_name」の step の run がありません"
    return
  fi
  # 式 (`${{ }}`) は Actions が実行前に展開するため、このテストでは再現できない。run は env の値だけで動く前提
  if grep -q '\${{' "$run_file"; then
    fail "$job: run が \${{ }} の式を含むため、このテストでは実行を再現できません"
    return
  fi

  # 下の run_step は env の値・shell をテストが与えるため、step の設定は YAML の値をここで確かめる。
  # if が always() でないと配布が失敗した job で step が動かず、continue-on-error が true でないと通知の失敗が
  # 配布の job を失敗にし、shell を指定すると run_step の `bash -e` と実行が食い違う (null は既定の shell)
  local key expected_value actual_value
  while IFS='=' read -r key expected_value; do
    actual_value="$(yq ".jobs.$job.steps[] | select(.name == \"$step_name\") | .$key" "$workflow")"
    [ "$actual_value" = "$expected_value" ] \
      || fail "$job: step の $key が「${actual_value}」(期待「${expected_value}」)"
  done << 'STEP_SETTINGS'
if=always()
continue-on-error=true
shell=null
env.SLACK_BOT_TOKEN=${{ secrets.SLACK_BOT_TOKEN }}
env.JOB_STATUS=${{ job.status }}
env.FLAVOR=${{ matrix.flavor }}
env.RUN_URL=${{ github.server_url }}/${{ github.repository }}/actions/runs/${{ github.run_id }}
STEP_SETTINGS

  # 配布が成功した時は投稿しない
  run_step "$run_file" "xoxb-test" "success" '{"ok":true}'
  local status=$?
  [ "$status" -eq 0 ] || fail "$job success: exit $status (期待 0)"
  [ "$(curl_calls)" -eq 0 ] || fail "$job success: curl が $(curl_calls) 回呼ばれた (期待 0 回)"
  grep -q "配布が成功したため Slack 通知をスキップしました" "$work_dir/stdout.log" \
    || fail "$job success: 成功でスキップした文が標準出力に出ていない"

  # 配布が失敗・取り消しの時は、失敗の文を通知チャンネルへ 1 回投稿する
  local job_status expected_text
  for job_status in failure cancelled; do
    run_step "$run_file" "xoxb-test" "$job_status" '{"ok":true}'
    status=$?
    [ "$status" -eq 0 ] || fail "$job $job_status: exit $status (期待 0)"
    if [ "$(curl_calls)" -ne 1 ]; then
      fail "$job $job_status: curl が $(curl_calls) 回呼ばれた (期待 1 回)"
      continue
    fi
    expected_text="❌ flutter-deploy $platform prod 失敗 ($job_status): https://github.com/bannzai/Pilll/actions/runs/1"
    [ "$(jq -r '.text' "$work_dir/curl.log")" = "$expected_text" ] \
      || fail "$job $job_status: 投稿の文が「$(jq -r '.text' "$work_dir/curl.log")」(期待「$expected_text」)"
    [ "$(jq -r '.channel' "$work_dir/curl.log")" = "$channel" ] \
      || fail "$job $job_status: 投稿先が「$(jq -r '.channel' "$work_dir/curl.log")」(期待「$channel」)"
  done

  # トークンが未設定の時は、失敗でも投稿せずに step を成功で終える
  run_step "$run_file" "" "failure" '{"ok":true}'
  status=$?
  [ "$status" -eq 0 ] || fail "$job トークン未設定: exit $status (期待 0)"
  [ "$(curl_calls)" -eq 0 ] || fail "$job トークン未設定: curl が $(curl_calls) 回呼ばれた (期待 0 回)"
  grep -q "SLACK_BOT_TOKEN が未設定のため Slack 通知をスキップしました" "$work_dir/stderr.log" \
    || fail "$job トークン未設定: スキップの文が標準エラーに出ていない"

  # Slack が ok:false を返した時は、step を失敗で終える
  run_step "$run_file" "xoxb-test" "failure" '{"ok":false,"error":"channel_not_found"}'
  status=$?
  [ "$status" -eq 1 ] || fail "$job Slack の ok:false: exit $status (期待 1)"
  grep -q "Slack 通知の送信に失敗しました" "$work_dir/stderr.log" \
    || fail "$job Slack の ok:false: 送信失敗の文が標準エラーに出ていない"
}

check_job ios iOS
check_job android Android

if [ "$failures" -ne 0 ]; then
  echo "$failures 件失敗しました" >&2
  exit 1
fi
echo "PASS: flutter-deploy の Slack 通知の step (iOS・Android)"
