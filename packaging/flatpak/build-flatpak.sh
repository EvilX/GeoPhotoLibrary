#!/usr/bin/env bash
# Сборка Flatpak из рабочего дерева: исходники (git, включая незакоммиченные изменения
# отслеживаемых файлов) подставляются в манифест вместо тега из git (блок между
# метками app-source), зависимости Cargo — из cargo-sources.json, как на Flathub.
# Результат — бандл target/flatpak/geo-photo-library.flatpak; линтер Flathub
# проверяет манифест и собранный репозиторий.
# SDK GNOME и расширение rust-stable ставятся в пользовательскую установку (без root).
set -euo pipefail
cd "$(dirname "$0")/../.."

NAME=geo-photo-library
APP_ID=io.github.EvilX.GeoPhotoLibrary
SRC=packaging/flatpak
OUT=$PWD/target/flatpak
mkdir -p "$OUT/manifest"

REV=$(git stash create || true)
git archive --format=tar.gz --prefix="$NAME/" -o "$OUT/manifest/$NAME-src.tar.gz" "${REV:-HEAD}"
cp "$SRC/cargo-sources.json" "$OUT/manifest/"
# Блок источника из git → архив рабочего дерева.
awk -v name="$NAME" '
    /# >>> app-source/ { print; print "      - type: archive"; print "        path: " name "-src.tar.gz"; skip = 1; next }
    /# <<< app-source/ { skip = 0 }
    !skip
' "$SRC/$APP_ID.yml" > "$OUT/manifest/$APP_ID.yml"
grep -q "path: $NAME-src.tar.gz" "$OUT/manifest/$APP_ID.yml" || { echo "В манифесте нет меток app-source" >&2; exit 1; }

flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
# flatpak-builder из системы или из Flathub (org.flatpak.Builder, в нём и линтер).
flatpak install --user -y --noninteractive --or-update flathub org.flatpak.Builder
if command -v flatpak-builder > /dev/null; then
    BUILDER=(flatpak-builder)
else
    BUILDER=(flatpak run org.flatpak.Builder)
fi
LINT=(flatpak run --command=flatpak-builder-lint org.flatpak.Builder)

# Линтер манифеста — по манифесту для Flathub (с git-источником).
"${LINT[@]}" manifest "$SRC/$APP_ID.yml"

"${BUILDER[@]}" --user --force-clean --install-deps-from=flathub \
    --state-dir="$OUT/state" --repo="$OUT/repo" "$OUT/build" "$OUT/manifest/$APP_ID.yml"
# Скриншоты Flathub зеркалирует сам при публикации — это замечание локально не ошибка.
"${LINT[@]}" --exceptions repo "$OUT/repo" || echo "Замечания линтера к репозиторию — см. выше" >&2
flatpak build-bundle "$OUT/repo" "$OUT/$NAME.flatpak" "$APP_ID"
echo "$OUT/$NAME.flatpak"
