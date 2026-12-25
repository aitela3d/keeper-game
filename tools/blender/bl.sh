#!/bin/zsh
# Запуск Blender в фоне: bl.sh script.py [аргументы]
# ВАЖНО: только с отдельным профилем в raw/. Без него запуск вычищает пакеты личных дополнений пользователя.
root="${0:A:h:h:h}"
export BLENDER_USER_RESOURCES="$root/raw/.blender_profile"
mkdir -p "$BLENDER_USER_RESOURCES"
s="$1"; shift
exec /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup --offline-mode --python-exit-code 1 -P "$s" -- "$@"
