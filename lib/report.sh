#!/usr/bin/env bash
# shellcheck shell=bash
# Rendering helpers shared by the text and JSON reporters.

keyaudit_rank() {
  case $1 in
    high) printf '3' ;;
    medium) printf '2' ;;
    low) printf '1' ;;
    *) printf '0' ;;
  esac
}

keyaudit_passes() {
  local severity=$1 threshold=$2
  [ "$(keyaudit_rank "$severity")" -ge "$(keyaudit_rank "$threshold")" ]
}

# keyaudit_redact VALUE -> keeps two leading and two trailing characters.
keyaudit_redact() {
  local value=$1
  local length=${#value}
  if [ "$length" -le 4 ]; then
    printf '****'
    return 0
  fi
  printf '%s****%s' "${value:0:2}" "${value: -2}"
}

keyaudit_json_escape() {
  local text=$1
  text=${text//\\/\\\\}
  text=${text//\"/\\\"}
  text=${text//$'\t'/\\t}
  printf '%s' "$text"
}

report_count() {
  local threshold=$1 findings=$2
  local file lineno name severity value count=0
  while IFS=$'\t' read -r file lineno name severity value; do
    keyaudit_passes "$severity" "$threshold" && count=$((count + 1))
  done < "$findings"
  printf '%s' "$count"
}

report_text() {
  local threshold=$1 findings=$2
  local file lineno name severity value
  while IFS=$'\t' read -r file lineno name severity value; do
    keyaudit_passes "$severity" "$threshold" || continue
    printf '%s:%s  %-6s %s = %s\n' "$file" "$lineno" "$severity" "$name" "$(keyaudit_redact "$value")"
  done < "$findings"
}

report_json() {
  local threshold=$1 findings=$2
  local file lineno name severity value first=1
  printf '{"threshold":"%s","findings":[' "$threshold"
  while IFS=$'\t' read -r file lineno name severity value; do
    keyaudit_passes "$severity" "$threshold" || continue
    if [ "$first" -eq 1 ]; then
      first=0
    else
      printf ','
    fi
    printf '{"file":"%s","line":%s,"name":"%s","severity":"%s","value":"%s"}' \
      "$(keyaudit_json_escape "$file")" "$lineno" \
      "$(keyaudit_json_escape "$name")" "$severity" \
      "$(keyaudit_json_escape "$(keyaudit_redact "$value")")"
  done < "$findings"
  printf ']}\n'
}

report_render() {
  local format=$1 threshold=$2 findings=$3
  case $format in
    json) report_json "$threshold" "$findings" ;;
    *) report_text "$threshold" "$findings" ;;
  esac
}
