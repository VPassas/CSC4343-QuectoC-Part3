#!/usr/bin/env bash
# Usage: bash show.sh 'print(x + 1);'
set -e
bash build.sh
printf '%s' "$1" | ./build/quectoc-ast > build/ast.dot
dot -Tsvg build/ast.dot -o build/ast.svg
explorer.exe "$(wslpath -w build/ast.svg)"
