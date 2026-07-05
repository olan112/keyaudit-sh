#!/usr/bin/env bash
# shellcheck shell=bash
# Name classification and single-line scanning for keyaudit.

KEYAUDIT_HIGH_RE='(SECRET|TOKEN|PASSWORD|PASSWD|PRIVATE_KEY|CREDENTIAL|API_KEY|ACCESS_KEY)'
KEYAUDIT_MEDIUM_RE='(KEY|AUTH|CERT|SALT|DSN|CONN)'
KEYAUDIT_LOW_RE='(URL|HOST|USER|ENDPOINT)'
KEYAUDIT_ALLOW_RE='^(PATH|HOME|PWD|OLDPWD|SHELL|TERM|LANG|LC_[A-Z_]+|EDITOR|PAGER|PS1|HISTFILE|XDG_[A-Z_]+)$'

# keyaudit_classify NAME -> prints high, medium, low, or nothing.
keyaudit_classify() {
  local name=$1
  if [[ $name =~ $KEYAUDIT_ALLOW_RE ]]; then
    return 0
  fi
  if [[ $name =~ $KEYAUDIT_HIGH_RE ]]; then
    printf 'high'
  elif [[ $name =~ $KEYAUDIT_MEDIUM_RE ]]; then
    printf 'medium'
  elif [[ $name =~ $KEYAUDIT_LOW_RE ]]; then
    printf 'low'
  fi
}

# keyaudit_extract_name LINE -> prints the assigned variable name, if any.
keyaudit_extract_name() {
  local line=$1
  if [[ $line =~ ^[[:space:]]*(export[[:space:]]+)?([A-Za-z_][A-Za-z0-9_]*)= ]]; then
    printf '%s' "${BASH_REMATCH[2]}"
  fi
}

# keyaudit_extract_value LINE -> prints everything after the first '='.
keyaudit_extract_value() {
  local line=$1
  case $line in
    *=*) printf '%s' "${line#*=}" ;;
  esac
}

# keyaudit_scan_file PATH -> tab separated findings: file, line, name, severity, value.
keyaudit_scan_file() {
  local file=$1
  local lineno=0
  local line name severity value
  while IFS= read -r line || [ -n "$line" ]; do
    lineno=$((lineno + 1))
    case $line in
      ''|\#*) continue ;;
    esac
    name=$(keyaudit_extract_name "$line")
    [ -n "$name" ] || continue
    severity=$(keyaudit_classify "$name")
    [ -n "$severity" ] || continue
    value=$(keyaudit_extract_value "$line")
    printf '%s\t%s\t%s\t%s\t%s\n' "$file" "$lineno" "$name" "$severity" "$value"
  done < "$file"
}
