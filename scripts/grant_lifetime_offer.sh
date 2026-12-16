#!/usr/bin/env bash
# 運営が選んだ利用者に、割引価格の買い切りオファーを指定した日時まで出すため、RevenueCat の LifetimeOffer entitlement を期限付きで付与する。
# アプリは付与の期限まで、利用日数の周期と 24 時間の表示期限によらずオファーを出す (lib/features/lifetime_offer/README.md)。
#
# 使い方:
#   scripts/grant_lifetime_offer.sh <RevenueCat の project ID> <Firebase Auth の uid> <期限の日時 (ISO 8601。例: 2026-12-20T23:59:59+09:00)>
#
# 前提: rc (RevenueCat CLI) にログイン済みであること (rc auth login)。
# 同じ利用者に期限の差が 2 時間以内の付与を重ねると、RevenueCat は重複として無視する (https://www.revenuecat.com/docs/api-v2 の grant_entitlement)。
# そのため同じ引数で実行し直しても付与は増えない。期限を延ばす時は 2 時間より後の期限で実行し直す。
set -euo pipefail

if [[ $# -ne 3 ]]; then
  echo "使い方: $0 <RevenueCat の project ID> <Firebase Auth の uid> <期限の日時 (ISO 8601)>" >&2
  exit 2
fi

project_id="$1"
uid="$2"

expires_at_milliseconds="$(python3 -I - "$3" <<'PYTHON'
import sys
from datetime import datetime, timezone

deadline = datetime.fromisoformat(sys.argv[1])
if deadline.tzinfo is None:
    sys.exit("期限の日時にはタイムゾーン (例: +09:00) を付ける")
if deadline <= datetime.now(timezone.utc):
    sys.exit("期限の日時は今より後にする")
print(int(deadline.timestamp() * 1000))
PYTHON
)"

entitlement_id="$(rc entitlements list --project-id "$project_id" --json --no-input --format '.data.items[] | select(.lookup_key == "LifetimeOffer") | .id')"
if [[ -z "$entitlement_id" ]]; then
  echo "project $project_id に lookup key が LifetimeOffer の entitlement が無い" >&2
  exit 1
fi

# 利用者が RevenueCat に居ない (アプリを起動していない・uid の誤り) 時は rc がエラーを出して止まる
customer_json="$(rc api POST "/projects/$project_id/customers/$uid/actions/grant_entitlement" \
  --body "{\"entitlement_id\":\"$entitlement_id\",\"expires_at\":$expires_at_milliseconds}" \
  --json --no-input)"
echo "$customer_json" | python3 -I -c '
import json, sys
from datetime import datetime
entitlement_id, uid = sys.argv[1], sys.argv[2]
customer = json.load(sys.stdin)
for item in customer["active_entitlements"]["items"]:
    if item["entitlement_id"] == entitlement_id:
        print("付与した: uid=" + uid + " 期限=" + datetime.fromtimestamp(item["expires_at"] / 1000).astimezone().isoformat())
        sys.exit(0)
sys.exit(f"付与の後の利用者に LifetimeOffer の有効な entitlement が無い: uid={uid}")
' "$entitlement_id" "$uid"
