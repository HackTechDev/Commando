#!/usr/bin/env bash
## Séquence 7, le final : montage de plus en plus rapide de tous les
## véhicules, pris dans les séquences déjà rendues (à lancer après elles),
## jusqu'au temps fort du second morceau ; puis le titre jusqu'à la fin de
## la musique. Écrit build/trailer/seq_07_final.mp4.
set -euo pipefail
cd "$(dirname "$0")/../.."
OUT=build/trailer
FONT=/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf
TITLE_TIME=15.5   # durée du titre, du temps fort à la fin de la musique
# séquence, instant du plan (s), durée de la coupe (s)
CUTS=(
	"02a_city 4.0 1.6"
	"02c_mantis 8.0 1.5"
	"02b_quad 0.3 1.4"
	"04_prometheus 15.0 1.3"
	"03a_boat 6.0 1.2"
	"05a_traffic 4.0 1.1"
	"05b_sabre 3.0 1.0"
	"05c_mrap 7.0 1.0"
	"05d_viper 3.0 0.9"
	"05e_technical 7.0 0.9"
	"06a_hexapod 4.0 0.8"
	"06b_hovercraft 3.0 0.8"
	"06c_reinforcements 16.0 0.75"
	"03c_rope 2.0 0.75"
)
inputs=()
filters=""
n=0
for cut in "${CUTS[@]}"; do
	read -r seq at length <<<"$cut"
	inputs+=(-ss "$at" -t "$length" -i "$OUT/seq_$seq.mp4")
	filters+="[$n:v]fps=30,scale=1920:1080,setsar=1[v$n];[$n:a]aresample=48000,aformat=channel_layouts=stereo[a$n];"
	n=$((n + 1))
done
# Titre : fond noir, « COMMANDO » qui apparaît, puis la ligne du dessous.
inputs+=(-f lavfi -t "$TITLE_TIME" -i "color=black:size=1920x1080:rate=30"
	-f lavfi -t "$TITLE_TIME" -i "anullsrc=channel_layout=stereo:sample_rate=48000")
title="drawtext=fontfile=$FONT:text=COMMANDO:fontsize=150:fontcolor=white:x=(w-text_w)/2:y=(h-text_h)/2-40:alpha='min(t/1.2,1)'"
line="drawtext=fontfile=$FONT:text='Infiltration tactique en temps réel':fontsize=40:fontcolor=0xC8C8C8:x=(w-text_w)/2:y=h/2+80:alpha='if(lt(t,2.5),0,min((t-2.5)/1.5,1))'"
filters+="[$n:v]$title,$line,fade=t=out:st=$(awk "BEGIN{print $TITLE_TIME-2}"):d=2,setsar=1[v$n];[$((n + 1)):a]anull[a$n];"
concat=""
for i in $(seq 0 "$n"); do concat+="[v$i][a$i]"; done
filters+="${concat}concat=n=$((n + 1)):v=1:a=1[v][a]"
ffmpeg -v error -y "${inputs[@]}" -filter_complex "$filters" -map "[v]" -map "[a]" \
	-c:v libx264 -crf 18 -pix_fmt yuv420p -c:a aac -b:a 48k "$OUT/seq_07_final.mp4"
echo "$OUT/seq_07_final.mp4 : $(ffprobe -v error -show_entries format=duration -of csv=p=0 "$OUT/seq_07_final.mp4") s"
