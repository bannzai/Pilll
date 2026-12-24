#!/usr/bin/env bash
# translation-screenshots workflow の撮影に使う Simulator を端末の名前で決め、UDID だけを標準出力に出す。
# 同じ名前の Simulator があればそれを使い、無ければ同じ名前の device type から作る (2 回目の実行では作った Simulator が見つかる)。
#
# 使い方: translation-screenshots-simulator.sh <端末の名前>
# 必要なコマンド: xcrun simctl・jq
# exit code: 0 は成功、1 は端末を用意できない (device type が無い・対応する runtime が無い・作成の失敗)、2 は引数の誤り
set -euo pipefail

if [ $# -ne 1 ] || [ -z "$1" ]; then
  echo "usage: translation-screenshots-simulator.sh <端末の名前>" >&2
  exit 2
fi
device="$1"

udid="$(xcrun simctl list devices available -j \
  | jq -r --arg name "$device" '[.devices[][] | select(.name == $name) | .udid] | first // empty')"

if [ -z "$udid" ]; then
  # 一番新しい runtime がこの端末に対応しているとは限らないため、対応する runtime の中で一番新しいものを選ぶ
  selected="$(xcrun simctl list runtimes -j | jq -r --arg name "$device" '
    [ .runtimes[]
      | select(.isAvailable)
      | . as $runtime
      | (.supportedDeviceTypes // [])[]
      | select(.name == $name)
      | { type: .identifier, runtime: $runtime.identifier, version: ($runtime.version | split(".") | map(tonumber)) }
    ] | max_by(.version) // empty | "\(.type) \(.runtime)"')"
  if [ -z "$selected" ]; then
    echo "::error::${device} の Simulator が無く、対応する runtime も無いため作れない" >&2
    exit 1
  fi
  echo "create: ${device} (${selected})" >&2
  udid="$(xcrun simctl create "$device" "${selected% *}" "${selected#* }")" || {
    echo "::error::${device} の Simulator を作れない (${selected})" >&2
    exit 1
  }
fi

printf '%s\n' "$udid"
