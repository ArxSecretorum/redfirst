#!/bin/sh

case "${0##*/}" in
    find)
        if [ "${RF_SCAN_FAILURE:-}" = discovery ] && [ "${2:-}" = -type ]; then
            printf './first.py\n'
            printf 'cannot traverse ./closed\n' >&2
            exit 1
        fi
        exec "$RF_REAL_FIND" "$@"
        ;;
    grep)
        if [ "${RF_SCAN_FAILURE:-}" = reading ] && [ "${1:-}" = -En ]; then
            "$RF_REAL_GREP" -En -- "$3" ./first.py /dev/null
            printf 'cannot read ./second.py\n' >&2
            exit 2
        fi
        exec "$RF_REAL_GREP" "$@"
        ;;
    awk)
        if [ "${RF_SCAN_FAILURE:-}" = classification ] && [ -n "${RF_SYM:-}" ]; then
            "$RF_REAL_AWK" "$1" ./first.py
            printf 'cannot classify ./second.py\n' >&2
            exit 2
        fi
        exec "$RF_REAL_AWK" "$@"
        ;;
esac
