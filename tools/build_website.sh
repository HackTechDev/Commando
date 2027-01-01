#!/usr/bin/env bash
# Construit le site web du jeu : exporte la version Linux, vérifie qu'elle se
# lance, exporte la version Windows, met le site à jour avec leurs archives,
# puis contrôle le résultat
# (empreinte, liens et images de la page). Les textes et les images du site ne
# changent pas.
#
# Usage :
#   ./tools/build_website.sh                 exporte et met le site à jour
#   ./tools/build_website.sh --no-export     reprend les archives les plus récentes de build/
#   ./tools/build_website.sh --serve [port]  sert ensuite le site en local (port 8000 par défaut)
#
# L'export demande un dossier de travail sans changement non commité : le site
# annonce le commit dont vient le jeu. Si le site est un dépôt git, la mise à
# jour y est commitée, sans rien pousser (update_website.sh).
#
# Le site est cherché dans la variable COMMANDO_WEBSITE, sinon dans
# ../Commando_website à côté du projet. Godot : voir export_linux.sh.

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SITE="${COMMANDO_WEBSITE:-$PROJECT_DIR/../Commando_website}"

export_game=true
serve=false
port=8000

die() {
	echo "$1" >&2
	exit 1
}

while [[ $# -gt 0 ]]; do
	case "$1" in
		--no-export)
			export_game=false
			;;
		--serve)
			serve=true
			if [[ "${2:-}" =~ ^[0-9]+$ ]]; then
				port="$2"
				shift
			fi
			;;
		-h|--help)
			sed -n '2,18p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
			exit 0
			;;
		*)
			echo "Option inconnue : $1 (voir --help)" >&2
			exit 2
			;;
	esac
	shift
done

# --- Préalables (avant de perdre du temps à exporter) ----------------------------
[[ -f "$SITE/index.html" ]] || die "Site introuvable : $SITE/index.html (indiquez son dossier par COMMANDO_WEBSITE)"
SITE="$(cd "$SITE" && pwd)"
# Même dossier pour les scripts appelés.
export COMMANDO_WEBSITE="$SITE"

# --- Export et mise à jour ---------------------------------------------------------
if $export_game; then
	changes="$(git -C "$PROJECT_DIR" status --porcelain)" || die "Le projet n'est pas un dépôt git : version inconnue."
	if [[ -n "$changes" ]]; then
		echo "$changes" >&2
		die "Changements non commités : commitez-les, ou reprenez la dernière archive avec --no-export."
	fi
	# Met lui-même le site à jour (update_website.sh), sauf si le jeu exporté
	# signale des erreurs au lancement.
	"$PROJECT_DIR/tools/export_linux.sh" --check
	"$PROJECT_DIR/tools/export_windows.sh"
else
	"$PROJECT_DIR/tools/update_website.sh"
fi

# --- Contrôle du site ----------------------------------------------------------------
(cd "$SITE/downloads" && sha256sum --check --quiet SHA256SUMS) || die "Empreinte de l'archive incorrecte dans $SITE/downloads"
missing=0
while read -r link; do
	if [[ ! -e "$SITE/$link" ]]; then
		echo "Fichier absent du site : $link" >&2
		missing=$((missing + 1))
	fi
done < <(grep -oE '(href|src)="[^"#]+"' "$SITE/index.html" | sed -E 's/^[a-z]+="([^"]*)"$/\1/' | grep -vE '^([a-z]+:|//)' | sort -u)
[[ $missing -eq 0 ]] || die "Site incomplet : $missing fichier(s) manquant(s)."
echo "Site prêt : $SITE"

# --- Service local ---------------------------------------------------------------------
if $serve; then
	echo "Site disponible sur http://localhost:$port (Ctrl+C pour arrêter)"
	exec python3 -m http.server "$port" --bind 127.0.0.1 --directory "$SITE"
fi
