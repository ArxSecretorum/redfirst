#!/bin/sh
set -eu

redfirst=$1
shell=$2
scenario=$3

rf() {
    "$shell" "$redfirst" "$@"
}

expect_status() {
    expected_status=$1
    shift
    actual_status=0
    "$@" || actual_status=$?
    if [ "$actual_status" -ne "$expected_status" ]; then
        printf 'Expected status %s, got %s\n' "$expected_status" "$actual_status" >&2
        return 1
    fi
}

record_red() {
    rf red probe --strict --expect-exit 1 --expect-text symptom -- "$@"
}

transition() {
    rf red probe --strict --expect-exit 1 --expect-text 'expected [literal] symptom' \
        -- sh ./check.sh 'same input' >/dev/null
    : > ready
    rf green probe --strict -- sh ./check.sh 'same input'
    rf log
}

argv_before_run() {
    record_red sh ./check.sh 'a b' c >/dev/null
    cp .redfirst/ledger ledger.before
    rm invoked
    : > ready
    expect_status 2 rf green probe --strict -- sh ./check.sh a 'b c'
    [ ! -e invoked ]
    cmp .redfirst/ledger ledger.before
    echo ARGV-REJECTED-BEFORE-RUN
}

cwd_before_run() {
    here=$(pwd -P)
    # An absolute config path points both invocations at the same journal.
    export REDFIRST_DIR="$here/state"
    record_red sh "$here/check.sh" >/dev/null
    cp state/ledger ledger.before
    mkdir other
    : > other/ready
    (cd other; expect_status 2 rf green probe --strict -- sh "$here/check.sh")
    [ ! -e other/invoked ]
    cmp state/ledger ledger.before
    echo CWD-REJECTED-BEFORE-RUN
}

literal_symptom() {
    expect_status 2 rf red probe --strict --expect-exit 1 \
        --expect-text 'expected .* symptom' -- sh ./check.sh
    [ ! -s .redfirst/ledger ]
    echo LITERAL-MATCH-REQUIRED
}

wrong_exit() {
    expect_status 2 rf red probe --strict --expect-exit 3 \
        --expect-text symptom -- sh ./check.sh
    [ ! -s .redfirst/ledger ]
    echo EXIT-MATCH-REQUIRED
}

missing_command() {
    expect_status 2 record_red ./absent-check-command
    [ ! -s .redfirst/ledger ]
    echo MISSING-COMMAND-REFUSED
}

builtin_exit() {
    expect_status 2 record_red exit 0
    [ ! -s .redfirst/ledger ]
    echo BUILTIN-RESULT-CAPTURED
}

still_red() {
    record_red sh ./check.sh >/dev/null
    cp .redfirst/ledger ledger.before
    expect_status 1 rf green probe --strict -- sh ./check.sh
    cmp .redfirst/ledger ledger.before
    echo STILL-OPEN
}

unexpected_green() {
    record_red sh ./check.sh >/dev/null
    cp .redfirst/ledger ledger.before
    : > broken-differently
    expect_status 2 rf green probe --strict -- sh ./check.sh
    cmp .redfirst/ledger ledger.before
    echo UNEXPECTED-FAILURE-REFUSED
}

legacy_cannot_replace_or_close() {
    record_red sh ./check.sh >/dev/null
    cp .redfirst/ledger ledger.before
    expect_status 2 rf red probe -- sh -c ': > unexpected-red; exit 1'
    expect_status 2 rf green probe -- sh -c ': > unexpected-green'
    [ ! -e unexpected-red ]
    [ ! -e unexpected-green ]
    cmp .redfirst/ledger ledger.before
    echo LEGACY-CANNOT-REPLACE-OR-CLOSE
}

legacy_log() {
    mkdir .redfirst
    printf '2026-08-17\tred\t1\tsh check.sh\tprobe\n' > .redfirst/ledger
    cp .redfirst/ledger ledger.before
    expect_status 2 rf green probe --strict -- sh check.sh
    [ ! -e invoked ]
    expect_status 1 rf log
    cmp .redfirst/ledger ledger.before
    # Options follow the claim, so a legacy claim can still be called --strict.
    rf red --strict -- sh -c 'exit 1' >/dev/null
    rf green --strict -- true >/dev/null
    echo OLD-ENTRY-KEPT
}

withdraw() {
    record_red sh ./check.sh >/dev/null
    rf drop probe -- criteria changed
    rf log
}

withdraw_multiline() {
    record_red sh ./check.sh >/dev/null
    cp .redfirst/ledger ledger.before
    expect_status 2 rf drop probe -- 'criteria
changed'
    cmp .redfirst/ledger ledger.before
    echo MULTILINE-REASON-REFUSED
}

starting_commit() {
    git init -q .
    git -c user.email=t@t -c user.name=t commit -q --allow-empty -m before
    before=$(git rev-parse --short=7 HEAD)
    record_red sh -c '
        git -c user.email=t@t -c user.name=t commit -q --allow-empty -m during &&
        printf "%s\n" symptom && exit 1
    ' >/dev/null
    after=$(git rev-parse --short=7 HEAD)
    [ "$before" != "$after" ]
    log=$(expect_status 1 rf log)
    printf '%s\n' "$log" | grep -qF "$before"
    if printf '%s\n' "$log" | grep -qF "$after"; then
        return 1
    fi
    echo STARTING-COMMIT-IN-LOG
}

"$scenario"
