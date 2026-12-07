#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/../.."
serial=${1:?Supply adb serial for the Android test device}
if [[ -z ${LOOPIN_TEST_SUPABASE_URL:-} ]]; then
  exec supabase/tests/run_backend_integration.sh "$0" "$serial"
fi
[[ "$LOOPIN_TEST_SUPABASE_URL" == "http://127.0.0.1:55321" ]]
adb -s "$serial" get-state | grep -qx device
if adb -s "$serial" reverse --list | grep -q 'tcp:55321'; then
  printf 'Android port 55321 already has a reverse mapping.\n' >&2
  exit 1
fi
adb -s "$serial" reverse tcp:55321 tcp:55321
trap 'adb -s "$serial" reverse --remove tcp:55321 >/dev/null' EXIT

python3 - <<'PY'
import json
import os
import urllib.error
import urllib.request

base = os.environ["LOOPIN_TEST_SUPABASE_URL"]
publishable = os.environ["LOOPIN_TEST_PUBLISHABLE_KEY"]
service = os.environ["LOOPIN_TEST_SERVICE_KEY"]

def post(path, key, data, prefer=None):
    headers = {"apikey": key, "Content-Type": "application/json"}
    if key == service:
        headers["Authorization"] = f"Bearer {key}"
    if prefer:
        headers["Prefer"] = prefer
    request = urllib.request.Request(base + path, json.dumps(data).encode(), headers)
    try:
        with urllib.request.urlopen(request, timeout=15) as response:
            body = response.read()
            return json.loads(body) if body else None
    except urllib.error.HTTPError as error:
        raise RuntimeError(f"Local fixture {path} failed: {error.code} {error.read().decode()}") from error

actors = {}
for actor in ("customer", "seller", "admin", "reported"):
    email = f"ui-{actor}@example.test"
    user = post("/auth/v1/signup", publishable, {"email": email, "password": "Loopin-local-ui-31!"})["user"]
    actors[actor] = user["id"]
    post("/rest/v1/profiles", service, {
        "id": user["id"], "role": "admin" if actor == "admin" else "user",
        "account_status": "active", "full_name": f"UI {actor}", "email": email
    })
post("/rest/v1/categories", service, {"id": "fixture", "name": "Fixture", "is_active": True})
post("/rest/v1/products", service, [
    {"id": f"10000000-0000-0000-0000-00000000000{i}", "seller_id": actors["seller"],
     "title": title, "price": 50000, "category_id": "fixture", "moderation_status": status}
    for i, title, status in [(1, "Produk UI transaksi", "pending"), (2, "Produk UI sengketa", "approved")]
])
post("/rest/v1/seller_payment_methods", service, {
    "seller_id": actors["seller"], "method_type": "bank_transfer", "method_name": "Transfer UI",
    "bank_name": "Bank Uji", "account_number": "12345", "account_holder": "Penjual Uji"
})
post("/rest/v1/reports", service, {
    "id": "30000000-0000-0000-0000-000000000001", "target_label": "Laporan UI",
    "reason": "Deskripsi menyesatkan", "target_type": "product",
    "reporter_id": actors["customer"], "product_id": "10000000-0000-0000-0000-000000000001",
})
PY

LOOPIN_ANDROID_E2E=1 flutter test --no-pub -d "$serial" \
  --dart-define="LOOPIN_TEST_PUBLISHABLE_KEY=$LOOPIN_TEST_PUBLISHABLE_KEY" \
  integration_test/marketplace_android_test.dart --reporter expanded
