#!/bin/bash
# Turn the mirror's display on or off.
#
# Replaces a hardcoded `wlr-randr --output HDMI-A-2`, which failed whenever the
# monitor was on the other HDMI port or absent: with nothing plugged in, labwc
# creates a headless output called NOOP-1 and the HDMI-A-2 name does not exist,
# so every call returned non-zero and the screen never woke.
#
# Usage: screen.sh on|off
set -u

export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/1000}"
export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-0}"

ACTION="${1:-}"
case "$ACTION" in
  on|off) ;;
  *) echo "usage: $0 on|off" >&2; exit 2 ;;
esac

LIST=$(wlr-randr 2>/dev/null) || { echo "screen.sh: wlr-randr failed (compositor not reachable)" >&2; exit 1; }

# Output names are the only unindented lines in wlr-randr's listing.
NAMES=$(printf '%s\n' "$LIST" | grep -E '^[^[:space:]]' | awk '{print $1}')
[ -n "$NAMES" ] && : || { echo "screen.sh: no outputs reported" >&2; exit 1; }

# Prefer a real HDMI output; fall back to whatever exists (NOOP-* when headless).
TARGET=$(printf '%s\n' "$NAMES" | grep -E '^HDMI' | head -n 1)
[ -n "$TARGET" ] || TARGET=$(printf '%s\n' "$NAMES" | head -n 1)

# Never disable a headless output. labwc exits when it has no enabled output,
# which drops the Wayland session, takes lightdm back to the greeter and leaves
# Electron unable to connect. With no monitor plugged in the only output is
# NOOP-*, so an "off" there would kill the session rather than blank a screen.
if [ "$ACTION" = "off" ] && [ "${TARGET#NOOP}" != "$TARGET" ]; then
  echo "screen.sh: $TARGET is headless (no monitor attached) - refusing to disable it"
  exit 0
fi

wlr-randr --output "$TARGET" --"$ACTION" || {
  echo "screen.sh: wlr-randr --output $TARGET --$ACTION failed" >&2
  exit 1
}
echo "screen.sh: $TARGET $ACTION"
