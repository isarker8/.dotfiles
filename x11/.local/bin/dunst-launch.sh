#!/bin/sh
# ~/.config/dunst/dunst-launch.sh

# Get the top workarea y-offset (bar height) from EWMH
# _NET_WORKAREA: x, y, width, height, ... (one per workspace, we take the first)
BAR_H=$(xprop -root _NET_WORKAREA | awk -F'[=,]' '{print $3}')

# Fallback if the property is missing
[ -z "$BAR_H" ] && BAR_H=20

# Patch the offset in a temp config
sed "s|^offset = .*|offset = (10, ${BAR_H})|" \
    ~/.config/dunst/dunstrc > /tmp/dunstrc.active

exec dunst -conf /tmp/dunstrc.active   
