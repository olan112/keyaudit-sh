#!/usr/bin/env bash
# Functional checks for bin/keyaudit.
set -u

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
KEYAUDIT="$ROOT_DIR/bin/keyaudit"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

PASS=0
FAIL=0

ok() {
  PASS=$((PASS + 1))
  printf 'ok   %s\n' "$1"
}

no() {
  FAIL=$((FAIL + 1))
  printf 'fail %s\n' "$1"
}

expect_status() {
  local label=$1 expected=$2 actual=$3
  if [ "$expected" -eq "$actual" ]; then
    ok "$label"
  else
    no "$label (want $expected, got $actual)"
  fi
}

expect_text() {
  local label=$1 needle=$2 haystack=$3
  case $haystack in
    *"$needle"*) ok "$label" ;;
    *) no "$label (missing $needle)" ;;
  esac
}

expect_absent() {
  local label=$1 needle=$2 haystack=$3
  case $haystack in
    *"$needle"*) no "$label (found $needle)" ;;
    *) ok "$label" ;;
  esac
}

cat > "$WORK/basic" <<'PROFILE'
# sample profile
export PATH=/usr/local/bin:/usr/bin
export GITHUB_TOKEN=ghp_sample_value
export DB_PASSWORD=hunter2
export API_URL=https://build.internal/api
export EDITOR=vim
PROFILE

output=$("$KEYAUDIT" --profile "$WORK/basic" --severity low 2>&1)
status=$?
expect_status "secret exports exit 1" 1 "$status"
expect_text "token reported" "GITHUB_TOKEN" "$output"
expect_text "password reported" "DB_PASSWORD" "$output"
expect_absent "PATH skipped" "PATH =" "$output"
expect_absent "EDITOR skipped" "EDITOR" "$output"
expect_absent "raw secret hidden" "hunter2" "$output"

output=$("$KEYAUDIT" --profile "$WORK/basic" --severity high 2>&1)
status=$?
expect_status "high threshold still fails" 1 "$status"
expect_absent "url below threshold" "API_URL" "$output"

cat > "$WORK/lowonly" <<'PROFILE'
export API_URL=https://build.internal/api
export DEPLOY_HOST=build01
PROFILE

output=$("$KEYAUDIT" --profile "$WORK/lowonly" --severity high 2>&1)
status=$?
expect_status "low findings ignored at high" 0 "$status"

output=$("$KEYAUDIT" --profile "$WORK/basic" --format json 2>&1)
status=$?
expect_status "json run exit 1" 1 "$status"
expect_text "json opens object" '{"threshold":"low","findings":[' "$output"
expect_text "json carries severity" '"severity":"high"' "$output"

cat > "$WORK/config.toml" <<'CONFIG'
# raised threshold for ci
threshold = "high"
format = "text"
CONFIG

output=$("$KEYAUDIT" --profile "$WORK/lowonly" --config "$WORK/config.toml" 2>&1)
status=$?
expect_status "config threshold applied" 0 "$status"

output=$("$KEYAUDIT" --profile "$WORK/missing" 2>&1)
status=$?
expect_status "missing profile exits 2" 2 "$status"

for extra in "$ROOT_DIR"/tests/cases/*.sh; do
  [ -f "$extra" ] || continue
  # shellcheck source=/dev/null
  . "$extra"
done

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
