#!/bin/bash
# Rend une séquence du trailer : tools/trailer/render.sh 01_opening
# → build/trailer/seq_01_opening.mp4 (1920×1080, 30 i/s, son du jeu),
# coupée entre « TRAILER_START » et « TRAILER_END ».
set -e
cd "$(dirname "$0")/../.."
seq=$1
G=${GODOT:-$HOME/JEUX/GODOT/Godot_v4.7.2-stable_linux.x86_64}
FPS=30
out=build/trailer
mkdir -p $out
# Fenêtre cachée (recouverte, réduite, autre bureau) : Godot ne dessine
# plus et l'enregistrement répète la dernière image. On garde la fenêtre au
# premier plan ; un compteur d'images faussé (images non dessinées) fait
# recommencer la séquence, trois fois au plus.
duration=$(grep -m1 "^duration = " scenes/trailer/seq_$seq.tscn | awk '{print $3}')
want=$(awk "BEGIN{printf \"%d\", $duration * $FPS + 0.5}")
for attempt in 1 2 3; do
	rm -f $out/seq_$seq.avi
	$G --path . --resolution 1920x1080 --always-on-top --write-movie $out/seq_$seq.avi --fixed-fps $FPS \
		res://scenes/trailer/seq_$seq.tscn > $out/seq_$seq.log 2>&1 || true
	grep -E "SCRIPT ERROR|Trailer :" -A2 $out/seq_$seq.log || true
	start=$(grep -m1 "^TRAILER_START" $out/seq_$seq.log | awk '{print $2}')
	end=$(grep -m1 "^TRAILER_END" $out/seq_$seq.log | awk '{print $2}')
	[ -n "$start" ] && [ -n "$end" ] || { echo "séquence $seq : début ou fin introuvable"; exit 1; }
	gap=$((want - (end - start)))
	[ ${gap#-} -le 3 ] && break
	echo "séquence $seq : $gap images non dessinées (fenêtre cachée ?), essai $attempt"
done
# Coupe d'après la fin réelle de la vidéo et la durée de la séquence.
total=$(ffprobe -v error -count_packets -select_streams v -show_entries stream=nb_read_packets -of csv=p=0 $out/seq_$seq.avi)
[ "$total" -gt "$want" ] || { echo "séquence $seq : vidéo trop courte ($total images pour $want)"; exit 1; }
end=$((total - 1))
start=$((end - want))
ffmpeg -v error -y -i $out/seq_$seq.avi -ss $(awk "BEGIN{printf \"%.3f\", $start / $FPS}") -to $(awk "BEGIN{printf \"%.3f\", $end / $FPS}") \
	-c:v libx264 -crf 18 -preset medium -pix_fmt yuv420p -r $FPS -c:a aac -b:a 192k -ar 48000 $out/seq_$seq.mp4
rm -f $out/seq_$seq.avi
echo "$out/seq_$seq.mp4 : $(ffprobe -v error -show_entries format=duration -of csv=p=0 $out/seq_$seq.mp4) s"
