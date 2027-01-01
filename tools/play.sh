#!/usr/bin/env bash
# Lance le jeu.
#
#   ./tools/play.sh                 depuis les sources : générique, puis menu
#   ./tools/play.sh --menu          le menu directement, sans générique
#   ./tools/play.sh sandbox         une carte par son nom (dossier de scenes/levels)
#   ./tools/play.sh res://scenes/levels/harbor/harbor.tscn   une scène par son chemin
#   ./tools/play.sh --export        le dernier binaire Linux exporté (build/linux)
#   ./tools/play.sh --list          les cartes disponibles
#
# Arguments après « -- » transmis à Godot (ex. : ./tools/play.sh sandbox -- --fullscreen).
# Variable GODOT : exécutable de Godot (sinon `godot` du PATH, sinon Godot 4.8
# dans ~/JEUX/GODOT).
set -euo pipefail
cd "$(dirname "$0")/.."

usage() {
	sed -n '2,13p' "tools/play.sh" | sed 's/^# \{0,1\}//'
}

godot_bin() {
	if [[ -n "${GODOT:-}" ]]; then
		echo "$GODOT"
	elif command -v godot >/dev/null 2>&1; then
		echo godot
	else
		echo "$HOME/JEUX/GODOT/Godot_v4.8-stable_linux.x86_64"
	fi
}

scene=""
export_mode=false
extra=()
while (($#)); do
	case "$1" in
		-h|--help) usage; exit 0 ;;
		--list)
			for dir in scenes/levels/*/; do
				name=$(basename "$dir")
				[[ -f "$dir$name.tscn" ]] && echo "$name"
			done
			exit 0 ;;
		--menu) scene="res://scenes/ui/main_menu.tscn" ;;
		--export) export_mode=true ;;
		--) shift; extra+=("$@"); break ;;
		-*) echo "Option inconnue : $1 (voir --help)" >&2; exit 2 ;;
		*)
			if [[ "$1" == res://* || "$1" == *.tscn ]]; then
				scene="$1"
			elif [[ -f "scenes/levels/$1/$1.tscn" ]]; then
				scene="res://scenes/levels/$1/$1.tscn"
			else
				echo "Carte inconnue : $1 (voir --list)" >&2
				exit 2
			fi ;;
	esac
	shift
done

if $export_mode; then
	if [[ -n "$scene" ]]; then
		echo "Le binaire exporté démarre toujours par le générique : pas de carte avec --export." >&2
		exit 2
	fi
	binary=$(ls -t build/linux/Commando-*.x86_64 2>/dev/null | head -1 || true)
	if [[ -z "$binary" ]]; then
		echo "Aucun binaire dans build/linux : lancer d'abord ./tools/export_linux.sh." >&2
		exit 1
	fi
	echo "Lancement de $binary"
	exec "$binary" "${extra[@]}"
fi

godot=$(godot_bin)
if [[ "$godot" != godot && ! -x "$godot" ]]; then
	echo "Godot introuvable : $godot (régler la variable GODOT)." >&2
	exit 1
fi
# Import préalable : les nouvelles classes (`class_name`) doivent être connues.
"$godot" --headless --path . --import >/dev/null 2>&1 || true
exec "$godot" --path . ${scene:+"$scene"} "${extra[@]}"
