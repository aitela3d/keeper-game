#!/bin/zsh
# Собирает build/Keeper.dmg для скачивания: приложение и ярлык папки программ.
set -e
root="${0:A:h:h}"; cd "$root"; box="build/dmg"; rm -rf "$box" build/Keeper.dmg; mkdir -p "$box"
ditto build/Keeper.app "$box/Keeper.app"; ln -s /Applications "$box/Applications"
hdiutil create -volname Keeper -srcfolder "$box" -fs APFS -format ULMO -ov build/Keeper.dmg | tail -1
rm -rf "$box"; hdiutil verify build/Keeper.dmg 2>&1 | tail -1; ls -lh build/Keeper.dmg | awk '{print $5}'
