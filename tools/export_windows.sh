#!/usr/bin/env bash
# Exporte le jeu en exécutable Windows x86_64 dans
# build/windows/Commando-<commit>-<AAMMJJ>.exe : identifiant court du commit
# exporté (suivi de « -modif » si le dossier de travail a des changements non
# commités) et date de l'export. L'archive porte les mêmes repères.
#
# Usage :
#   ./tools/export_windows.sh             exporte
#   ./tools/export_windows.sh --debug     exporte en mode débogage (avec la console : Commando-….console.exe)
#   ./tools/export_windows.sh --archive   exporte puis range le dossier dans build/Commando-windows-<commit>-<AAMMJJ>.zip (sans les ressources UFO:AI)
#   ./tools/export_windows.sh --run       exporte puis lance le jeu avec Wine (s'il est installé)
#   ./tools/export_windows.sh --no-site   exporte sans toucher au site web
#
# Si le site web existe (COMMANDO_WEBSITE, sinon ../Commando_website), chaque
# export d'un commit propre, hors débogage, fait aussi l'archive et met le
# site à jour (update_website.sh).
#
# Les textures et cartes UFO:AI ne sont pas dans l'exécutable : sous Windows,
# placer le dossier CommandoAsset à côté du dossier du jeu (comme
# build/CommandoAsset à côté de build/windows), ou indiquer leurs chemins par
# les variables COMMANDO_TEXTURES et COMMANDO_MAPS.
#
# L'icône et les informations de version du fichier .exe ne sont pas posées
# (il faudrait rcedit) : le jeu marche sans.
#
# L'exécutable Godot est pris dans la variable GODOT, sinon dans le PATH
# (godot, godot4), sinon à l'emplacement par défaut ci-dessous.

set -euo pipefail

DEFAULT_GODOT="$HOME/JEUX/GODOT/Godot_v4.8-stable_linux.x86_64"
PRESET="Windows"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="$PROJECT_DIR/build/windows"
# Version : identifiant court du commit ; date de l'export : AAMMJJ.
commit="$(git -C "$PROJECT_DIR" describe --always --dirty=-modif 2>/dev/null || echo inconnu)"
stamp="$commit-$(date +%y%m%d)"
NAME="Commando-$stamp.exe"
ARCHIVE="Commando-windows-$stamp.zip"
BINARY="$OUT_DIR/$NAME"
ASSETS="$PROJECT_DIR/../CommandoAsset"
ASSETS_LINK="$PROJECT_DIR/build/CommandoAsset"

mode="--export-release"
run=false
archive=false
site=true

while [[ $# -gt 0 ]]; do
	case "$1" in
		--debug)
			mode="--export-debug"
			;;
		--run)
			run=true
			;;
		--archive)
			archive=true
			;;
		--no-site)
			site=false
			;;
		-h|--help)
			sed -n '2,28p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
			exit 0
			;;
		*)
			echo "Option inconnue : $1 (voir --help)" >&2
			exit 2
			;;
	esac
	shift
done

# --- Localisation de Godot ---------------------------------------------------
godot="${GODOT:-}"
if [[ -z "$godot" ]]; then
	godot="$(command -v godot || command -v godot4 || true)"
fi
if [[ -z "$godot" && -x "$DEFAULT_GODOT" ]]; then
	godot="$DEFAULT_GODOT"
fi
if [[ -z "$godot" || ! -x "$godot" ]]; then
	echo "Godot introuvable. Indiquez son chemin : GODOT=/chemin/vers/godot $0" >&2
	exit 1
fi

# --- Vérification des modèles d'export ---------------------------------------
# « 4.8.stable.official.6b1d9928d » -> « 4.8.stable »
version="$("$godot" --version | cut -d. -f1-4 | sed 's/\.official$//')"
templates="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$version"
template="windows_release_x86_64.exe"
[[ "$mode" == "--export-debug" ]] && template="windows_debug_x86_64.exe"
if [[ ! -f "$templates/$template" ]]; then
	echo "Modèle d'export Windows absent : $templates/$template" >&2
	echo "Installez-le depuis l'éditeur (Éditeur > Gérer les modèles d'export)," >&2
	echo "ou tirez-le du paquet Godot_v${version%.stable}-stable_export_templates.tpz :" >&2
	echo "  unzip -j <paquet>.tpz templates/$template -d $templates" >&2
	exit 1
fi

# --- Export -------------------------------------------------------------------
echo "Godot  : $godot ($version)"
echo "Sortie : $BINARY"
rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR"

log="$(mktemp)"
trap 'rm -f "$log"' EXIT
if ! "$godot" --headless --path "$PROJECT_DIR" "$mode" "$PRESET" "$BINARY" >"$log" 2>&1; then
	cat "$log" >&2
	echo "Échec de l'export." >&2
	exit 1
fi
# Godot peut renvoyer 0 malgré une erreur : on vérifie le fichier produit.
if [[ ! -s "$BINARY" ]]; then
	cat "$log" >&2
	echo "Échec de l'export : $BINARY manquant." >&2
	exit 1
fi
if grep -qE "^(ERROR|SCRIPT ERROR)" "$log"; then
	echo "Export terminé, mais Godot a signalé des erreurs :" >&2
	grep -E -A1 "^(ERROR|SCRIPT ERROR)" "$log" >&2
fi
echo "Export réussi : $(du -sh "$OUT_DIR" | cut -f1) dans build/windows/"

# --- Ressources UFO:AI -----------------------------------------------------------
if [[ -d "$ASSETS" ]]; then
	if [[ ! -e "$ASSETS_LINK" ]]; then
		ln -s ../../CommandoAsset "$ASSETS_LINK"
		echo "Lien build/CommandoAsset -> ../../CommandoAsset créé (textures et cartes)."
	fi
else
	echo "Attention : $ASSETS introuvable ; le jeu tournera sans textures ni cartes UFO:AI" >&2
	echo "(ou indiquez-les par COMMANDO_TEXTURES et COMMANDO_MAPS)." >&2
fi

# --- Site web : seulement un commit propre, en version finale ---------------------
SITE="${COMMANDO_WEBSITE:-$PROJECT_DIR/../Commando_website}"
if $site && [[ -f "$SITE/index.html" ]]; then
	if [[ "$mode" == "--export-debug" ]]; then
		echo "Site web non mis à jour : export de débogage."
		site=false
	elif [[ "$commit" == *-modif || "$commit" == "inconnu" ]]; then
		echo "Site web non mis à jour : changements non commités ($commit)."
		site=false
	else
		archive=true
	fi
else
	site=false
fi

# --- Archive ----------------------------------------------------------------------
if $archive; then
	if ! command -v zip >/dev/null; then
		echo "zip introuvable : archive non faite." >&2
		exit 1
	fi
	zipfile="$PROJECT_DIR/build/$ARCHIVE"
	rm -f "$zipfile"
	(cd "$PROJECT_DIR/build" && zip -qr "$zipfile" windows)
	echo "Archive : build/$ARCHIVE ($(du -sh "$zipfile" | cut -f1)), sans les ressources UFO:AI."
fi
if $site; then
	"$PROJECT_DIR/tools/update_website.sh" "$PROJECT_DIR/build/$ARCHIVE"
fi

# --- Lancement ----------------------------------------------------------------------
if $run; then
	if ! command -v wine >/dev/null; then
		echo "Wine introuvable : copiez build/windows/ sur une machine Windows." >&2
		exit 1
	fi
	cd "$OUT_DIR"
	exec wine "$BINARY"
else
	echo "Pour jouer sous Windows : copier build/windows/ (et CommandoAsset à côté), lancer $NAME"
fi
