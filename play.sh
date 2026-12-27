#!/bin/sh
cd "$(dirname "$0")" || exit 1
GODOT="$(command -v godot || echo "$HOME/.local/bin/godot")"
[ -d .godot/imported ] || "$GODOT" --headless --path . --import
exec "$GODOT" --path . "$@"
