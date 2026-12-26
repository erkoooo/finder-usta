#!/bin/bash
S="$1"; export DEVELOPER_DIR=$(ls -d /Applications/Xcode_26*.app | sort -V | tail -1)/Contents/Developer; xcodebuild -version | head -1
Test/oynat.sh "$PWD/kitaplik" 2>&1 | grep -v 'no platform load\|warning\|^ *[0-9]* |\|^ *|\|^$' | head -60
L=(); for l in avformat avcodec swresample swscale avutil dav1d; do L+=(kitaplik/x86_64/lib/lib$l.a); done; for l in VideoToolbox CoreMedia CoreVideo CoreFoundation Security; do L+=(-framework $l); done; xcrun clang -O1 Motor/film.c Test/dene2.c -IMotor -Ikitaplik/x86_64/include "${L[@]}" -o /tmp/dene2 2>&1 | grep error; /tmp/dene2 Test/video/{tel.3gp,eski.flv,h264.mkv} | head -40
bash kur.sh 2>&1 | grep -v "^İYİ\|no platform" | tail -5
A="/Applications/Finder Usta.app"; ditto "cikti/Finder Usta.app" "$A"; for k in resim:Resim film:Film; do pluginkit -a "$A/Contents/PlugIns/FinderUsta${k#*:}.appex"; pluginkit -e use -i local.finderusta.app.${k%:*}; done; /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$A"; sleep 3
system_profiler SPAudioDataType | head -30; mkdir -p ~/v; cp Test/video/* ~/v/
screencapture -x "$S/a.png"; for f in h264.mkv vp9.webm tel.3gp film.wmv; do (qlmanage -p ~/v/$f >/dev/null 2>&1 &) ; sleep 5; screencapture -x "$S/ql-$f.png"; pkill qlmanage; sleep 1; done
log show --last 60s --style compact --predicate 'subsystem == "local.finderusta"' | cut -c1-300
for f in $(ls ~/Library/Logs/DiagnosticReports/*.ips | grep -i "finderusta\|oynat"); do python3 - "$f" <<'Y'
import json,sys
d=json.loads(open(sys.argv[1]).read().split('\n',1)[1])
print(sys.argv[1][-40:],d.get('exception'),json.dumps(d.get('asi',{}))[:300])
r=d.get('usedImages',[])
for t in d.get('threads',[]):
  if t.get('triggered'): print('  '+' < '.join(f"{r[k['imageIndex']].get('name','?')}:{k.get('symbol','?')[:70]}" for k in t['frames'][:14]))
if 'lastExceptionBacktrace' in d: print('  istisna: '+' < '.join(k.get('symbol','?')[:80] for k in d['lastExceptionBacktrace'][:10]))
Y
done
