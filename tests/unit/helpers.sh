#!/usr/bin/env bash
# Loaded before each test: epicli's functions plus a few assertions.
for lib in common packages configs conflicts commands; do
    source "$ROOT/lib/$lib.sh"
done

equals()   { [ "$1" = "$2" ] || { echo "expected [$1], got [$2]"; return 1; }; }
contains() { [[ "$1" == *"$2"* ]] || { echo "expected [$2] in: $1"; return 1; }; }
lacks()    { [[ "$1" != *"$2"* ]] || { echo "did not expect [$2] in: $1"; return 1; }; }
