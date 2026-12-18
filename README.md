# ssh-config-composer

Keeps my ssh config in small fragments instead of one growing file. Each
fragment is a normal ssh config snippet; `bin/ssh-config-build` reads them in
filename order and writes one file for `~/.ssh/config`. It started as a way to
keep database backup hosts separate from day-to-day machines.

## What it does

- Reads every `*.conf` file in the fragments directory, sorted by filename.
- Splits each fragment into `Host` blocks and keeps the last definition of a
  pattern, so `20-work.conf` can override a `db-*` block from `10-base.conf`.
- Leaves the body of each block alone, including indentation and comments that
  sit inside the block.
- Writes to a temp file next to the target and moves it into place, so a failed
  run never leaves a half-written config.
- Exits `2` on bad arguments and prints the output path when it finishes.

## Usage

```sh
bin/ssh-config-build --fragments examples/fragments --out build/ssh_config
bin/ssh-config-build --settings examples/ssh-config.toml
```

The settings file is a flat TOML file with two keys, `fragments` and `out`.
Command-line flags win over the file.

## Caveats

- Only `Host` blocks are merged; `Match` blocks and lines before the first
  `Host` are dropped.
- Duplicate patterns match as written, so `db-*` and `db-?` are different keys.
- The output is not validated; run `ssh -G somehost` if something looks odd.

## Tests

```sh
bash tests/run-tests.sh
```
