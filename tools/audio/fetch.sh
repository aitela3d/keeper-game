#!/bin/zsh
# Скачивает звуки CC0 с OpenGameArt в raw/audio/<набор>/ (список sources.txt) и дописывает CREDITS.md.
root="${0:A:h:h:h}"; cd "$root"; mkdir -p raw/audio
get(){ local d="raw/audio/$1"; shift; mkdir -p "$d"; for f in "$@"; do o="$d/${f//\%20/_}"; [[ -s "$o" ]] || curl -sf -C - -m 600 -A asset-fetcher -o "$o" "https://opengameart.org/sites/default/files/$f" || echo "не скачано: $f"
  case "$o" in *.zip|*.7z) mkdir -p "$d/x"; bsdtar -xf "$o" -C "$d/x" ;; esac; done }
while read -r line; do a=(${=line}); [[ -n "$a" ]] && get $a & done < tools/audio/sources.txt; wait
grep -q OpenGameArt CREDITS.md || { echo; echo "## OpenGameArt, лицензия CC0, https://opengameart.org"; echo; while read -r s rest; do echo "- $s: https://opengameart.org/content/$s"; done < tools/audio/sources.txt; } >> CREDITS.md
