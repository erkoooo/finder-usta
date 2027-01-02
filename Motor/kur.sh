#!/bin/bash
# Builds the video engine: FFmpeg with only the parts that read and decode, under the LGPL, plus dav1d for AV1. Every library is static.
# $1: folder for the result, $2: arm64 or x86_64 on a Mac, nothing on Linux
set -euo pipefail
FF=n9.0.3; DAV=1.5.5
mkdir -p "$1"; O="$(cd "$1" && pwd)"; M="${2:-}"; W="$(mktemp -d)"; cd "$W"
[ -d ffmpeg ] || git clone -q --depth 1 -b $FF https://github.com/FFmpeg/FFmpeg.git ffmpeg
[ -d dav1d ] || git clone -q --depth 1 -b $DAV https://github.com/videolan/dav1d.git dav1d
EK=(); N=$(getconf _NPROCESSORS_ONLN); CAP=""
if [ -n "$M" ]; then
  SDK=$(xcrun --show-sdk-path); CAP="-arch $M -mmacosx-version-min=12.0 -isysroot $SDK"
  EK=(--enable-cross-compile --target-os=darwin --arch=$M --cc=clang "--extra-cflags=$CAP" "--extra-ldflags=$CAP" --enable-videotoolbox --enable-hwaccel=h264_videotoolbox,hevc_videotoolbox,vp9_videotoolbox,av1_videotoolbox,mpeg4_videotoolbox,mpeg2_videotoolbox)
  C=$M; [ $M = arm64 ] && C=aarch64
  L=$(for a in $CAP; do printf "'%s'," "$a"; done)
  cat > dav.ini <<I
[binaries]
c = 'clang'
objc = 'clang'
ar = 'ar'
strip = 'strip'
nasm = 'nasm'
[built-in options]
c_args = [${L%,}]
c_link_args = [${L%,}]
objc_args = [${L%,}]
[host_machine]
system = 'darwin'
cpu_family = '$C'
cpu = '$C'
endian = 'little'
I
  CROSS="--cross-file dav.ini"
fi
meson setup davk dav1d ${CROSS:-} --prefix "$O" --libdir lib --default-library static --buildtype release -Denable_tools=false -Denable_tests=false >/dev/null
ninja -C davk install >/dev/null
mkdir -p ffk; cd ffk
PKG_CONFIG_LIBDIR="$O/lib/pkgconfig" ../ffmpeg/configure --prefix="$O" --pkg-config=pkg-config --pkg-config-flags=--static --disable-everything --disable-autodetect --disable-programs --disable-doc --disable-network --disable-avdevice --disable-avfilter --enable-static --disable-shared --enable-pic --enable-libdav1d "${EK[@]}" \
  --enable-protocol=file \
  --enable-demuxer=matroska,flv,live_flv,avi,asf,mov,ogg,mpegts,mpegps,mp3,wav,w64,aiff,flac,aac,ac3,eac3,dts,dtshd,truehd,caf,ape,wv,amr,au \
  --enable-parser=h264,hevc,vp8,vp9,av1,mpeg4video,mpegvideo,h263,vc1,aac,aac_latm,ac3,mpegaudio,opus,vorbis,flac,dca,mlp,mjpeg \
  --enable-bsf=extract_extradata,vp9_superframe_split,aac_adtstoasc \
  --enable-decoder=h264,hevc,vp8,vp9,av1,libdav1d,mpeg4,msmpeg4v1,msmpeg4v2,msmpeg4v3,mpeg1video,mpeg2video,h263,h263i,flv,vp6,vp6a,vp6f,flashsv,flashsv2,wmv1,wmv2,wmv3,wmv3image,vc1,vc1image,mjpeg,theora,prores,dvvideo,cinepak,indeo3,indeo4,indeo5,huffyuv,ffvhuff,ffv1,rawvideo,svq1,svq3,msvideo1,msrle,mss1,mss2,png \
  --enable-decoder=aac,aac_latm,mp3,mp2,mp1,ac3,eac3,dca,truehd,mlp,opus,vorbis,flac,alac,wmav1,wmav2,wmapro,wmalossless,wmavoice,amrnb,amrwb,nellymoser,speex,adpcm_ms,adpcm_ima_wav,adpcm_swf,gsm_ms,pcm_s16le,pcm_s16be,pcm_u8,pcm_s24le,pcm_s32le,pcm_f32le,pcm_f64le,pcm_mulaw,pcm_alaw > yapilandir.txt || { tail -20 yapilandir.txt ffbuild/config.log; exit 1; }
grep -E '^License' yapilandir.txt
make -j$N >/dev/null 2>&1 || make 2>&1 | tail -20
make install >/dev/null; ls "$O/lib"
