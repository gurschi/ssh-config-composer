#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(cd -- "${script_dir}/.." && pwd)
build="${repo_root}/bin/ssh-config-build"

tmp_root=$(mktemp -d)
trap 'rm -rf -- "$tmp_root"' EXIT

failures=0

ok() {
  printf 'ok - %s\n' "$1"
}

not_ok() {
  printf 'not ok - %s\n' "$1"
  failures=$((failures + 1))
}

fragments="${tmp_root}/fragments"
mkdir -p -- "$fragments"
cp -- "${repo_root}"/examples/fragments/*.conf "$fragments/"

out="${tmp_root}/out/ssh_config"
"$build" --fragments "$fragments" --out "$out" > /dev/null

if [ -f "$out" ]; then ok "output file written"; else not_ok "output file written"; fi
if grep -q 'User backups' "$out"; then ok "later fragment wins"; else not_ok "later fragment wins"; fi

db_blocks=$(grep -c '^Host db-\*' "$out" || true)
if [ "$db_blocks" -eq 1 ]; then ok "duplicate host collapsed"; else not_ok "duplicate host collapsed"; fi

if grep -q 'ServerAliveInterval 60' "$out"; then ok "base block kept"; else not_ok "base block kept"; fi
if grep -q 'User deploy' "$out"; then not_ok "overridden user removed"; else ok "overridden user removed"; fi

if "$build" --out "${tmp_root}/nope" > /dev/null 2>&1; then
  not_ok "missing fragments rejected"
else
  ok "missing fragments rejected"
fi

settings="${tmp_root}/settings.toml"
settings_out="${tmp_root}/from-settings"
printf 'fragments = "%s"\nout = "%s"\n' "$fragments" "$settings_out" > "$settings"
"$build" --settings "$settings" > /dev/null
if [ -f "$settings_out" ]; then ok "settings file drives build"; else not_ok "settings file drives build"; fi

if [ "$failures" -ne 0 ]; then
  printf '%d check(s) failed\n' "$failures" >&2
  exit 1
fi
printf 'all checks passed\n'
