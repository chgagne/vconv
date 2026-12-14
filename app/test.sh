#!/bin/bash
# Lance « swift test » en donnant explicitement le greffon de macros de Swift
# Testing : avec les seuls Command Line Tools, la compilation incrémentale perd
# parfois ce greffon (« plugin for module 'TestingMacros' not found »).
cd "$(dirname "$0")" || exit 1
p="$(dirname "$(dirname "$(xcrun -f swift)")")/lib/swift/host/plugins/testing"
[ -d "$p" ] && exec swift test -Xswiftc -plugin-path -Xswiftc "$p" "$@"
exec swift test "$@"
