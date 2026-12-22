#!/usr/bin/env sh
set -eu

cd "$(dirname "$0")"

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
	printf '%s\n' 'Godot 4 wurde nicht gefunden. Unter Arch Linux: sudo pacman -S godot' >&2
	exit 1
fi

"$godot_bin" --headless --path . --import
exec "$godot_bin" --path . "$@"
