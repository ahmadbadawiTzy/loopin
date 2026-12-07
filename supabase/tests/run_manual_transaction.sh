#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/../.."
container=$(docker run --detach --rm --network none \
  -e POSTGRES_HOST_AUTH_METHOD=trust postgres:16-alpine -c wal_level=logical)
trap 'docker stop "$container" >/dev/null' EXIT

for _ in {1..30}; do
  if docker exec "$container" pg_isready -h 127.0.0.1 -U postgres >/dev/null 2>&1; then
    break
  fi
  sleep 1
done

for sql in \
  supabase/tests/fixtures/marketplace_baseline.sql \
  supabase/migrations/20261207010000_c2c_marketplace_flow.sql \
  supabase/migrations/20261207020000_manual_payment_and_phase0_fixes.sql \
  supabase/migrations/20261207030000_repair_manual_transaction_contracts.sql \
  supabase/migrations/20261207040000_atomic_admin_actions.sql \
  supabase/tests/manual_transaction.test.sql \
  supabase/tests/admin_actions.test.sql \
  supabase/migrations/20261207050000_hosted_policy_alignment.sql \
  supabase/migrations/20261207060000_fullstack_consistency_fixes.sql \
  supabase/migrations/20261207070000_realtime_notifications_and_chat.sql \
  supabase/tests/hosted_policy_alignment.test.sql
do
  docker exec --interactive "$container" psql -U postgres -v ON_ERROR_STOP=1 < "$sql"
done
