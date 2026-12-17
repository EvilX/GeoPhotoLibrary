#!/usr/bin/env bash
# Пересоздаёт packaging/flatpak/cargo-sources.json по Cargo.lock — зависимости Cargo
# для сборки Flatpak без сети (так требует Flathub). Запускать после каждого
# изменения Cargo.lock; устаревший файл ловит тест tests/flatpak.rs.
# Генератор — flatpak-cargo-generator.py из flatpak-builder-tools, в своём venv.
set -euo pipefail
cd "$(dirname "$0")/../.."

TOOLS=$PWD/target/flatpak/tools
GEN=$TOOLS/flatpak-cargo-generator.py
mkdir -p "$TOOLS"
if [ ! -f "$GEN" ]; then
    curl -sSfL -o "$GEN" https://raw.githubusercontent.com/flatpak/flatpak-builder-tools/master/cargo/flatpak-cargo-generator.py
fi
if [ ! -x "$TOOLS/venv/bin/python" ]; then
    python3 -m venv "$TOOLS/venv"
    "$TOOLS/venv/bin/pip" install -q aiohttp tomlkit
fi
"$TOOLS/venv/bin/python" -I "$GEN" Cargo.lock -o packaging/flatpak/cargo-sources.json
echo packaging/flatpak/cargo-sources.json
