#!/usr/bin/env bash
set -euo pipefail

dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# Load the installer helpers without invoking the package manager.
source "$dir/mc2.install"
test_dir=$(mktemp -d)
trap 'rm -rf -- "$test_dir"' EXIT

legacy="$test_dir/legacy.conf"
printf '# Local settings\n  MINIWM_EXPERIMENT_UID = "1000"\nMC2_GREETER=1' > "$legacy"
migrate_windowserver_uid "$legacy"
printf '# Local settings\n  MINIWM_EXPERIMENT_UID = "1000"\nMC2_GREETER=1\nMC2_EXPERIMENT_UID=1000\n' > "$test_dir/expected"
cmp "$test_dir/expected" "$legacy"
migrate_windowserver_uid "$legacy"
cmp "$test_dir/expected" "$legacy"

current="$test_dir/current.conf"
printf 'MC2_EXPERIMENT_UID=1001\n' > "$current"
cp "$current" "$test_dir/expected"
migrate_windowserver_uid "$current"
cmp "$test_dir/expected" "$current"

expect_failure() {
    local config="$test_dir/invalid.conf"
    printf '%s\n' "$@" > "$config"
    cp "$config" "$test_dir/expected"
    if migrate_windowserver_uid "$config" 2> "$test_dir/error"; then
        printf 'Expected migration to reject %s\n' "$*" >&2
        return 1
    fi
    cmp "$test_dir/expected" "$config"
}

expect_failure 'MINIWM_EXPERIMENT_UID=1000' 'MC2_EXPERIMENT_UID=1001'
expect_failure 'MINIWM_EXPERIMENT_UID=1000' 'MINIWM_EXPERIMENT_UID=1001'
expect_failure 'MINIWM_EXPERIMENT_UID=4294967295'
expect_failure 'MINIWM_EXPERIMENT_UID=$(exit 0)'
expect_failure 'MC2_GREETER=1'
printf 'PASS: WindowServer UID migration\n'
