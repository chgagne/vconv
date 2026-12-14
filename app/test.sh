#!/bin/bash
# Lance « swift test » avec la chaîne d'outils de Xcode si présente (voir env.sh).
cd "$(dirname "$0")" || exit 1
. ./env.sh
exec swift test "$@"
