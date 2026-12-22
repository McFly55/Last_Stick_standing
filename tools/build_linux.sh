#!/usr/bin/env sh
set -eu

cd "$(dirname "$0")/.."

if [ -n "${GODOT_BIN:-}" ]; then
	godot_bin="$GODOT_BIN"
else
	godot_bin=""
	for candidate in godot godot4; do
		if command -v "$candidate" >/dev/null 2>&1; then
			godot_bin="$candidate"
			break
		fi
	done
fi

if [ -z "$godot_bin" ]; then
	printf '%s\n' 'Godot 4 wurde nicht gefunden. Setze GODOT_BIN oder installiere Godot.' >&2
	exit 1
fi

"$godot_bin" --headless --path . --import
mkdir -p build
"$godot_bin" --headless --path . --export-release "Linux" build/last-stick-standing.x86_64
printf '%s\n' 'Fertig: build/last-stick-standing.x86_64'
