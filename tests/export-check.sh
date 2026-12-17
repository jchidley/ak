#!/bin/bash
set -euo pipefail

fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
mkdir -p "$fixture"/{bin,secrets,services}

cat >"$fixture/bin/gpg" <<'SH'
#!/bin/bash
if [[ ${FAKE_GPG_FAIL:-0} == 1 ]]; then
    printf 'partial synthetic value'
    exit 1
fi
printf 'synthetic value'
SH
chmod +x "$fixture/bin/gpg"
printf 'name: Fixture\nenv_var: FIXTURE_KEY\n' >"$fixture/services/fixture.yaml"
touch "$fixture/secrets/fixture.gpg"
export AK_DIR="$fixture" PATH="$fixture/bin:$PATH"

fail() {
    printf 'FAIL: %s\n' "$1" >&2
    exit 1
}

expect_rejected() {
    local reason="$1" output
    if output=$(bash bin/ak export fixture 2>"$fixture/stderr"); then
        fail "export succeeded despite: $reason"
    fi
    [[ -z "$output" ]] || fail "failed export wrote to stdout: $reason"
    grep -Fq "$reason" "$fixture/stderr" || fail "missing diagnostic: $reason"
}

output=$(FAKE_GPG_FAIL=0 bash bin/ak export fixture)
[[ "$output" == 'export FIXTURE_KEY=synthetic\ value' ]] ||
    fail 'successful export did not return a shell-quoted assignment'

FAKE_GPG_FAIL=1 expect_rejected 'credential unavailable'
rm -- "$fixture/secrets/fixture.gpg"
expect_rejected 'No secret stored'

touch "$fixture/secrets/fixture.gpg"
printf 'export: false\n' >>"$fixture/services/fixture.yaml"
expect_rejected 'service is not exportable'

printf 'Explicit export: success, failed decrypt, missing secret, and export:false checks passed.\n'
