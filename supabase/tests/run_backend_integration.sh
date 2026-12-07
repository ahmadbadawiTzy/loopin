#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/../.."
stack_dir=$(mktemp -d)
project_id="loopin-integration-$$"
db="supabase_db_$project_id"

cleanup() {
  supabase stop --workdir "$stack_dir" --no-backup > "$stack_dir/stop.log" 2>&1
}
supabase init --workdir "$stack_dir" > "$stack_dir/init.log" 2>&1
python3 - "$stack_dir/supabase/config.jsonc" "$project_id" <<'PY'
import re
import sys
from pathlib import Path

config = Path(sys.argv[1])
text = config.read_text()
text = re.sub(r'"project_id": "[^"]+"', f'"project_id": "{sys.argv[2]}"', text, count=1)
text = re.sub(r'\b5432([0-9])\b', r'5532\1', text)
text, count = re.subn(
    r'"additional_redirect_urls": \[[^\]]*\]',
    '"additional_redirect_urls": ["id.loopin.app://auth-callback"]',
    text,
    count=1,
)
if count != 1:
    raise SystemExit("Supabase local redirect setting not found")
config.write_text(text)
PY
trap cleanup EXIT
if ! supabase start --workdir "$stack_dir" \
  -x realtime,imgproxy,postgres-meta,studio,edge-runtime,logflare,vector,supavisor \
  > "$stack_dir/start.log" 2>&1
then
  printf 'Local stack failed to start. See %s/start.log\n' "$stack_dir" >&2
  exit 1
fi

# The stack provides real auth and storage schemas. Supply only the test domain schema.
sed -n '/^create table public.profiles/,$p' supabase/tests/fixtures/marketplace_baseline.sql |
  docker exec -i "$db" psql -U postgres -v ON_ERROR_STOP=1
for sql in \
  supabase/migrations/20261201000000_wishlist_items.sql \
  supabase/migrations/20261207010000_c2c_marketplace_flow.sql \
  supabase/migrations/20261207020000_manual_payment_and_phase0_fixes.sql \
  supabase/migrations/20261207030000_repair_manual_transaction_contracts.sql \
  supabase/migrations/20261207040000_atomic_admin_actions.sql \
  supabase/migrations/20261207050000_hosted_policy_alignment.sql \
  supabase/migrations/20261207060000_fullstack_consistency_fixes.sql \
  supabase/migrations/20261207070000_realtime_notifications_and_chat.sql \
  supabase/tests/fixtures/hosted_like_orders.sql
do
  docker exec -i "$db" psql -U postgres -v ON_ERROR_STOP=1 < "$sql"
done

local_status=$(supabase status --workdir "$stack_dir" -o env 2>/dev/null)
get_key() {
  printf '%s\n' "$local_status" | sed -n "s/^${1}=\"\\(.*\\)\"$/\\1/p"
}
export LOOPIN_TEST_SUPABASE_URL=http://127.0.0.1:55321
export LOOPIN_TEST_MAIL_URL=http://127.0.0.1:55324
export LOOPIN_TEST_PUBLISHABLE_KEY="$(get_key PUBLISHABLE_KEY)"
export LOOPIN_TEST_SERVICE_KEY="$(get_key SERVICE_ROLE_KEY)"
test -n "$LOOPIN_TEST_PUBLISHABLE_KEY" && test -n "$LOOPIN_TEST_SERVICE_KEY"
if (( $# > 0 )); then
  "$@"
else
  flutter test --no-pub integration --reporter expanded
fi
