#!/bin/sh
# The same invocation observes each project state. The marker also lets a
# refusal test distinguish rejecting the command from rejecting its result.
printf '%s\n' "$@" > invoked
if [ -f ready ]; then
    exit 0
fi
if [ -f broken-differently ]; then
    printf '%s\n' 'unrelated failure' >&2
    exit 1
fi
printf '%s\n' 'expected [literal] symptom' >&2
exit 1
