#!/usr/bin/env bash
# shellcheck shell=bash
# config.sh - fragment discovery, host block merging, tiny toml reader

toml_value() {
  local file=$1
  local key=$2
  local line value
  if [ ! -f "$file" ]; then
    return 1
  fi
  while IFS= read -r line; do
    case "$line" in
      ''|\#*) continue ;;
    esac
    case "$line" in
      "$key"*=*)
        value=${line#*=}
        value=${value%%#*}
        value=$(printf '%s\n' "$value" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e 's/^"//' -e 's/"$//')
        printf '%s\n' "$value"
        return 0
        ;;
    esac
  done < "$file"
  return 1
}

list_fragments() {
  local dir=$1
  find "$dir" -maxdepth 1 -type f -name '*.conf' -print | LC_ALL=C sort
}

merge_fragments() {
  local dir=$1
  local files=()
  local file
  while IFS= read -r file; do
    files+=("$file")
  done < <(list_fragments "$dir")

  if [ "${#files[@]}" -eq 0 ]; then
    printf '# ssh-config-build: no fragments in %s\n' "$dir"
    return 0
  fi

  awk '
    function flush() {
      if (key == "") {
        return
      }
      if (!(key in seen)) {
        order[++count] = key
        seen[key] = 1
      }
      body[key] = block
      key = ""
      block = ""
    }
    /^[[:space:]]*Host[[:space:]]/ {
      flush()
      key = $0
      sub(/^[[:space:]]+/, "", key)
      sub(/[[:space:]]+$/, "", key)
      block = key "\n"
      next
    }
    /^[[:space:]]*$/ {
      next
    }
    {
      if (key == "") {
        next
      }
      block = block $0 "\n"
    }
    END {
      flush()
      for (i = 1; i <= count; i++) {
        if (i > 1) {
          printf "\n"
        }
        printf "%s", body[order[i]]
      }
    }
  ' "${files[@]}"
}
