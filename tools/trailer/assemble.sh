#!/bin/bash
# Assemble le trailer : séquences rendues (build/trailer/seq_*.mp4, dans
# l'ordre de leur numéro), musique (intro.ogg puis outro.ogg) par-dessus le
# son du jeu baissé ; écrit build/trailer/trailer.mp4 et la version du jeu,
# trailer.ogv, dans le dossier des vidéos.
set -e
cd "$(dirname "$0")/../.."
out=build/trailer
videos=${COMMANDO_VIDEOS:-../CommandoAsset/videos}
mkdir -p "$videos"
ls $out/seq_*.mp4 | sort > $out/list.txt
sed -i "s|^|file '$PWD/|; s|$|'|" $out/list.txt
ffmpeg -v error -y -f concat -safe 0 -i $out/list.txt -c copy $out/sequences.mp4
length=$(ffprobe -v error -show_entries format=duration -of csv=p=0 $out/sequences.mp4)
fade=$(awk "BEGIN{printf \"%.2f\", $length - 3}")
# Musique continue (les deux morceaux enchaînés), coupée à la longueur du
# trailer avec un fondu final ; son du jeu à -9 dB dessous.
ffmpeg -v error -y -i $out/sequences.mp4 -i assets/musics/intro.ogg -i assets/musics/outro.ogg -filter_complex \
	"[1:a][2:a]concat=n=2:v=0:a=1,atrim=0:$length,afade=t=out:st=$fade:d=3[music];[0:a]volume=-9dB[game];[music][game]amix=inputs=2:duration=first:normalize=0[a]" \
	-map 0:v -map "[a]" -c:v copy -c:a aac -b:a 192k $out/trailer.mp4
ffmpeg -v error -y -i $out/trailer.mp4 -vf scale=1280:720 -c:v libtheora -q:v 7 -c:a libvorbis -q:a 5 "$videos/trailer.ogv"
echo "$out/trailer.mp4 et $videos/trailer.ogv : $length s"
