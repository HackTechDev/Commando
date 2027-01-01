#!/usr/bin/env bash
# Exporte le jeu en exécutable Linux x86_64 dans
# build/linux/Commando-<commit>-<AAMMJJ>.x86_64 : identifiant court du commit
# exporté (suivi de « -modif » si le dossier de travail a des changements non
# commités) et date de l'export. L'archive porte les mêmes repères.
#
# Usage :
#   ./tools/export_linux.sh             exporte
#   ./tools/export_linux.sh --debug     exporte en mode débogage
#   ./tools/export_linux.sh --check     exporte puis lance le jeu sans affichage 10 s pour repérer les erreurs de script
#   ./tools/export_linux.sh --run       exporte puis lance le jeu
#   ./tools/export_linux.sh --archive   exporte puis range l'exécutable dans build/Commando-linux-<commit>-<AAMMJJ>.tar.gz (sans les ressources UFO:AI)
#   ./tools/export_linux.sh --no-site   exporte sans toucher au site web
#
# Si le site web existe (COMMANDO_WEBSITE, sinon ../Commando_website), chaque
# export d'un commit propre, hors débogage, fait aussi l'archive et met le
# site à jour (update_website.sh).
#
# L'exécutable Godot est pris dans la variable GODOT, sinon dans le PATH
# (godot, godot4), sinon à l'emplacement par défaut ci-dessous.

set -euo pipefail

DEFAULT_GODOT="$HOME/JEUX/GODOT/Godot_v4.8-stable_linux.x86_64"
PRESET="Linux"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="$PROJECT_DIR/build/linux"
# Version : identifiant court du commit ; date de l'export : AAMMJJ.
commit="$(git -C "$PROJECT_DIR" describe --always --dirty=-modif 2>/dev/null || echo inconnu)"
stamp="$commit-$(date +%y%m%d)"
NAME="Commando-$stamp.x86_64"
ARCHIVE="Commando-linux-$stamp.tar.gz"
BINARY="$OUT_DIR/$NAME"
# Textures et cartes UFO:AI : le jeu les cherche dans ../CommandoAsset à côté
# de son dossier, donc build/CommandoAsset.
ASSETS="$PROJECT_DIR/../CommandoAsset"
ASSETS_LINK="$PROJECT_DIR/build/CommandoAsset"

mode="--export-release"
check=false
run=false
archive=false
site=true

while [[ $# -gt 0 ]]; do
	case "$1" in
		--debug)
			mode="--export-debug"
			;;
		--check)
			check=true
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
			sed -n '2,20p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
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
template="linux_release.x86_64"
[[ "$mode" == "--export-debug" ]] && template="linux_debug.x86_64"
if [[ ! -f "$templates/$template" ]]; then
	echo "Modèle d'export Linux absent : $templates/$template" >&2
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
chmod +x "$BINARY"
echo "Export réussi : $(du -sh "$BINARY" | cut -f1) dans build/linux/"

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

# --- Vérification ---------------------------------------------------------------
# Le jeu exporté refuse parfois un script que l'éditeur accepte : on le lance
# sans affichage le temps de compiler les scripts et d'ouvrir le générique.
if $check; then
	echo "Vérification : lancement sans affichage…"
	run_log="$(mktemp)"
	timeout 120 "$BINARY" --headless --quit-after 600 >"$run_log" 2>&1 || true
	# Ressources encore tenues quand on coupe le jeu (« … at exit ») : sans
	# conséquence, ce ne sont pas des erreurs du jeu.
	sed -i -E '/^ERROR: .* at exit/d' "$run_log"
	if grep -qE "^(ERROR|SCRIPT ERROR)" "$run_log"; then
		grep -E -A1 "^(ERROR|SCRIPT ERROR)" "$run_log" >&2
		rm -f "$run_log"
		echo "Le jeu exporté signale des erreurs." >&2
		exit 1
	fi
	rm -f "$run_log"
	echo "Vérification réussie : aucune erreur au lancement."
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
	tarball="$PROJECT_DIR/build/$ARCHIVE"
	tar -czf "$tarball" -C "$PROJECT_DIR/build" linux
	echo "Archive : build/$ARCHIVE ($(du -sh "$tarball" | cut -f1)), sans les ressources UFO:AI."
fi
if $site; then
	"$PROJECT_DIR/tools/update_website.sh" "$PROJECT_DIR/build/$ARCHIVE"
fi

# --- Lancement ----------------------------------------------------------------------
if $run; then
	cd "$OUT_DIR"
	exec "$BINARY"
else
	echo "Pour jouer : ./build/linux/$NAME   (ou : ./tools/export_linux.sh --run)"
fi
