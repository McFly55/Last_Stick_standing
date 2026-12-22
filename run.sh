#!/usr/bin/env sh
set -eu

cd "$(dirname "$0")"

if [ -n "${GODOT_BIN:-}" ]; then
	exec "$GODOT_BIN" --path . "$@"
fi

for candidate in godot godot4; do
	if command -v "$candidate" >/dev/null 2>&1; then
		exec "$candidate" --path . "$@"
	fi
done

printf '%s\n' 'Godot 4 wurde nicht gefunden. Unter Arch Linux: sudo pacman -S godot' >&2
exit 1
