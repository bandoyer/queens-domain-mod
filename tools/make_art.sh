#!/bin/bash
# Draws the compass marks (white and grey, the mod adds the color). Run from the repo root; needs ImageMagick.
# marker and ring are laid over the whole dial: 210 screen units = 420 px, dial center at 210,210.
O=mods/SecretSense/art; mkdir -p $O; I="-size 420x420 xc:none"
magick $I -stroke '#120d06' -strokewidth 7 -draw 'stroke-linejoin round fill #ffffff path "M210 11 L239 66 L210 90 L181 66 Z"' \
  -stroke none -draw 'fill #6a6a6a path "M210 13 L237 66 L210 88 Z"' PNG32:$O/marker.png
magick \( $I -fill none -stroke '#ffffff70' -strokewidth 40 -draw 'circle 210,210 210,56' -channel A -blur 0x9 +channel \) \
  \( $I -fill none -stroke '#ffffffb0' -strokewidth 16 -draw 'circle 210,210 210,60' -channel A -blur 0x3 +channel \) \
  \( $I -fill none -stroke '#ffffff' -strokewidth 5 -draw 'circle 210,210 210,63' \) -background none -layers flatten PNG32:$O/ring.png
magick -size 64x64 xc:none -fill none -draw 'stroke-linecap round stroke-linejoin round stroke #120d06 stroke-width 20 path "M14 42 L32 22 L50 42"' \
  -draw 'stroke-linecap round stroke-linejoin round stroke #ffffff stroke-width 10 path "M14 42 L32 22 L50 42"' PNG32:$O/tick.png
