#!/bin/zsh
# Usage: scripts/changelog-notes.sh 0.7.2  -> prints that version's section of CHANGELOG.md
set -euo pipefail
cd "$(dirname "$0")/.."
awk -v v="$1" '
  $0 ~ "^## \\[" v "\\]" { on = 1; next }
  on && /^## \[/ { exit }
  on && /^\[[0-9.]+\]: / { exit }
  on { print }
' CHANGELOG.md | sed -e '/./,$!d' | sed -e :a -e '/^\n*$/{$d;N;ba' -e '}'
