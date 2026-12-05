#!/usr/bin/env bash
# Before/after PhotoAIVideo-style ad videos, 1080x1350.
# seq:   tools/before_after.sh seq   before.png after_overlay.png end.png out.mp4 photo1 photo2 photo3 photo4
# split: tools/before_after.sh split split_overlay.png end.png out.mp4 photo1 photo2 photo3
set -e
MODE=$1; shift; W=$(mktemp -d)
kb(){ # in, zoomexpr, xexpr, w, h, frames, out
 ffmpeg -y -loglevel error -loop 1 -i "$1" -vf "scale=-2:2700,crop='min(iw,2160)':2700,scale=2160:2700:force_original_aspect_ratio=increase,crop=2160:2700,zoompan=z='$2':x='$3':y='ih/2-(ih/zoom/2)':d=$6:s=$4x$5:fps=30,format=yuv420p" -frames:v $6 -c:v libx264 -preset veryfast -crf 20 "$7"; }
if [ "$MODE" = seq ]; then
 B=$1; O=$2; E=$3; OUT=$4; shift 4
 ffmpeg -y -loglevel error -loop 1 -i "$B" -vf format=yuv420p -r 30 -t 3.2 -c:v libx264 -preset veryfast -crf 20 $W/b.mp4
 i=0; Z=("1+0.0022*on" "1.22-0.0022*on" "1.15" "1+0.002*on"); X=("iw/2-(iw/zoom/2)" "iw/2-(iw/zoom/2)" "(iw-iw/zoom)*on/72" "(iw-iw/zoom)*(1-on/72)")
 for P in "$@"; do kb "$P" "${Z[$i]}" "${X[$i]}" 1080 1350 72 $W/c$i.mp4; i=$((i+1)); done
 ffmpeg -y -loglevel error -i $W/c0.mp4 -i $W/c1.mp4 -i $W/c2.mp4 -i $W/c3.mp4 -i "$O" -filter_complex "[0][1]xfade=transition=fade:duration=0.4:offset=2.0[a];[a][2]xfade=transition=fade:duration=0.4:offset=3.8[b];[b][3]xfade=transition=fade:duration=0.4:offset=5.6[c];[c][4]overlay=0:0,format=yuv420p[v]" -map "[v]" -c:v libx264 -preset veryfast -crf 20 $W/mid.mp4
 ffmpeg -y -loglevel error -loop 1 -i "$E" -vf format=yuv420p -r 30 -t 2.8 -c:v libx264 -preset veryfast -crf 20 $W/e.mp4
 ffmpeg -y -loglevel error -i $W/b.mp4 -i $W/mid.mp4 -i $W/e.mp4 -filter_complex "[0][1]xfade=transition=wipeleft:duration=0.5:offset=2.7[a];[a][2]xfade=transition=fade:duration=0.4:offset=9.8,format=yuv420p[v]" -map "[v]" -c:v libx264 -preset veryfast -crf 23 -movflags +faststart "$OUT"
else
 O=$1; E=$2; OUT=$3; shift 3; i=0
 for P in "$@"; do
  ffmpeg -y -loglevel error -i "$P" -vf "scale=1080:670:force_original_aspect_ratio=increase,crop=1080:670" $W/s$i.png
  convert "$P" -resize 2160x1340^ -gravity center -extent 2160x1340 $W/l$i.jpg
  ffmpeg -y -loglevel error -loop 1 -i $W/l$i.jpg -vf "zoompan=z='1+0.0016*on':x='iw/2-(iw/zoom/2)+on*2':y='ih/2-(ih/zoom/2)':d=96:s=1080x670:fps=30,format=yuv420p" -frames:v 96 -c:v libx264 -preset veryfast -crf 20 $W/m$i.mp4
  ffmpeg -y -loglevel error -loop 1 -i $W/s$i.png -i $W/m$i.mp4 -filter_complex "[0]scale=1080:670,format=yuv420p[t];color=white:s=1080x1350:r=30:d=3.2[bg];[bg][t]overlay=0:0:shortest=1[a];[a][1]overlay=0:680,format=yuv420p" -t 3.2 -r 30 -c:v libx264 -preset veryfast -crf 20 $W/seg$i.mp4
  i=$((i+1)); done
 ffmpeg -y -loglevel error -i $W/seg0.mp4 -i $W/seg1.mp4 -i $W/seg2.mp4 -i "$O" -filter_complex "[0][1]xfade=transition=fade:duration=0.3:offset=2.9[a];[a][2]xfade=transition=fade:duration=0.3:offset=5.8[b];[b][3]overlay=0:0,format=yuv420p[v]" -map "[v]" -c:v libx264 -preset veryfast -crf 20 $W/mid.mp4
 ffmpeg -y -loglevel error -loop 1 -i "$E" -vf format=yuv420p -r 30 -t 2.8 -c:v libx264 -preset veryfast -crf 20 $W/e.mp4
 ffmpeg -y -loglevel error -i $W/mid.mp4 -i $W/e.mp4 -filter_complex "[0][1]xfade=transition=fade:duration=0.4:offset=8.6,format=yuv420p[v]" -map "[v]" -c:v libx264 -preset veryfast -crf 23 -movflags +faststart "$OUT"
fi
rm -rf $W; echo "$OUT"
