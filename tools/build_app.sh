#!/bin/zsh
# Собирает build/Keeper.app: установленный движок + файл данных игры. Второй запуск обновляет приложение на месте.
# Имя в папке программ английское, а в самой игре название следует за языком в настройках.
set -e
name="Keeper"; id="io.github.aitela3d.keeper"; region="en"
root="${0:A:h:h}"; cd "$root"; mkdir -p build; touch build/.gdignore
godot --headless --path . --import > build/import.log 2>&1
godot --headless --path . --export-pack "Mac" "$root/build/smotritel.pck" > build/export.log 2>&1
grep -E "ERROR|SCRIPT" build/export.log | grep -v "resources still in use" | sort -u | head || true
app="build/$name.app"; rm -rf "$app"; mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
eng="$(readlink -f "$(command -v godot)")"; [[ "$eng" == *Contents/MacOS* ]] || eng=/Applications/Godot.app/Contents/MacOS/Godot
lipo "$eng" -thin arm64 -output "$app/Contents/MacOS/Smotritel" 2>/dev/null || cp "$eng" "$app/Contents/MacOS/Smotritel"
chmod +x "$app/Contents/MacOS/Smotritel"
mv build/smotritel.pck "$app/Contents/Resources/Smotritel.pck"; cp assets/icon/icon.icns "$app/Contents/Resources/icon.icns"
cp CREDITS.md docs/licenses/godot.txt "$app/Contents/Resources/"
cat > "$app/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>$name</string><key>CFBundleDisplayName</key><string>$name</string>
<key>CFBundleExecutable</key><string>Smotritel</string><key>CFBundleIdentifier</key><string>$id</string>
<key>CFBundleIconFile</key><string>icon.icns</string><key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0.0</string><key>CFBundleVersion</key><string>1</string>
<key>CFBundleDevelopmentRegion</key><string>$region</string><key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSApplicationCategoryType</key><string>public.app-category.games</string><key>NSHighResolutionCapable</key><true/>
<key>LSArchitecturePriority</key><array><string>arm64</string></array>
</dict></plist>
P
xattr -cr "$app"; codesign --force --deep -s - "$app" 2>&1 | grep -v replacing || true
codesign --verify --deep "$app" && du -sh "$app"
# Приложение обязано видеть настоящее сохранение, а проверки только своё.
"$app/Contents/MacOS/Smotritel" --headless -- where 2>/dev/null | grep -x "сохранение: user://save.json" || { echo "ОШИБКА: приложение не видит сохранение"; exit 1; }
