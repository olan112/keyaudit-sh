#!/usr/bin/env bash
# shellcheck shell=bash
# Extra cases: config precedence and severity boundaries.

cat > "$WORK/medium" <<'PROFILE'
export DEPLOY_AUTH=service-ticket-42
export SIGNING_KEY=ab12cd34
PROFILE

output=$("$KEYAUDIT" --profile "$WORK/medium" --severity high 2>&1)
status=$?
expect_status "medium findings ignored at high" 0 "$status"

output=$("$KEYAUDIT" --profile "$WORK/medium" --severity medium 2>&1)
status=$?
expect_status "medium findings reported" 1 "$status"
expect_text "auth reported" "DEPLOY_AUTH" "$output"

cat > "$WORK/strict.toml" <<'CONFIG'
threshold = "high"
CONFIG

output=$("$KEYAUDIT" --profile "$WORK/medium" --config "$WORK/strict.toml" --severity low 2>&1)
status=$?
expect_status "cli severity beats config" 1 "$status"
expect_text "key reported" "SIGNING_KEY" "$output"
