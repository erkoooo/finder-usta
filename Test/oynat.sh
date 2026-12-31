#!/bin/bash
# Builds the player alone and tries it with every sample film. $1: the folder with the engine
set -e; cd "$(dirname "$0")/.."; M=$(uname -m); W=$(mktemp -d); B=(); for l in avformat avcodec swresample swscale avutil dav1d; do B+=("$1/$M/lib/lib$l.a"); done; for l in VideoToolbox CoreMedia CoreVideo CoreFoundation Security; do B+=(-framework $l); done
xcrun clang -O2 -c Motor/film.c -I"$1/$M/include" -o "$W/film.o"
xcrun swiftc -O -parse-as-library -import-objc-header Motor/film.h Ek/Film/Oynatici.swift Test/oynat.swift "$W/film.o" "${B[@]}" -o "$W/oynat"
"$W/oynat" Test/video/{h264.mkv,hevc10.mkv,vp9.webm,av1.webm,eski.flv,xvid.avi,film.wmv,tel.3gp}

