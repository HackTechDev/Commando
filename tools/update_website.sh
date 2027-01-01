#!/usr/bin/env bash
# Met à jour le site web du jeu avec une archive exportée : copie l'archive
# dans downloads/ (l'ancienne est retirée), refait SHA256SUMS, et remplace
# dans index.html le nom de l'archive, celui de l'exécutable, la version
# (commit), la date et la taille. Si le site est un dépôt git, la page et
# l'empreinte sont commitées (sans rien pousser) ; l'archive, elle, n'est pas
# suivie.
#
# Usage :
#   ./tools/update_website.sh                    prend l'archive la plus récente de build/
#   ./tools/update_website.sh <archive.tar.gz>   prend cette archive
#
# Le site est cherché dans la variable COMMANDO_WEBSITE, sinon dans
# ../Commando_website à côté du projet. `export_linux.sh` appelle ce script
# après chaque export.

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SITE="${COMMANDO_WEBSITE:-$PROJECT_DIR/../Commando_website}"
MONTHS=(janvier février mars avril mai juin juillet août septembre octobre novembre décembre)

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
	sed -n '2,15p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
	exit 0
fi

archive="${1:-}"
if [[ -z "$archive" ]]; then
	archive="$(ls -t "$PROJECT_DIR"/build/Commando-linux-*.tar.gz 2>/dev/null | head -n 1 || true)"
fi
if [[ -z "$archive" || ! -f "$archive" ]]; then
	echo "Archive introuvable : lancez d'abord ./tools/export_linux.sh --archive" >&2
	exit 1
fi
page="$SITE/index.html"
if [[ ! -f "$page" ]]; then
	echo "Site introuvable : $page (indiquez-le par COMMANDO_WEBSITE)" >&2
	exit 1
fi

# « Commando-linux-<commit>-<AAMMJJ>.tar.gz »
name="$(basename "$archive")"
if [[ ! "$name" =~ ^Commando-linux-(.+)-([0-9]{2})([0-9]{2})([0-9]{2})\.tar\.gz$ ]]; then
	echo "Nom d'archive inattendu : $name (attendu : Commando-linux-<commit>-<AAMMJJ>.tar.gz)" >&2
	exit 1
fi
commit="${BASH_REMATCH[1]}"
year="20${BASH_REMATCH[2]}"
month="${MONTHS[$((10#${BASH_REMATCH[3]} - 1))]}"
day="$((10#${BASH_REMATCH[4]}))"
[[ "$day" == "1" ]] && day="1er"
binary="$(tar -tzf "$archive" | grep -E '\.x86_64$' | head -n 1 | xargs -r basename)"
if [[ -z "$binary" ]]; then
	echo "Pas d'exécutable .x86_64 dans $name" >&2
	exit 1
fi
size="$(( ($(stat -c %s "$archive") + 500000) / 1000000 ))"

# --- Archive et empreinte -------------------------------------------------------
mkdir -p "$SITE/downloads"
for old in "$SITE"/downloads/Commando-linux-*.tar.gz; do
	[[ -e "$old" && "$(basename "$old")" != "$name" ]] && rm -f "$old"
done
cp "$archive" "$SITE/downloads/$name"
(cd "$SITE/downloads" && sha256sum "$name" > SHA256SUMS)

# --- Page -----------------------------------------------------------------------
sed -E -i \
	-e "s/Commando-linux-[A-Za-z0-9-]+-[0-9]{6}\.tar\.gz/$name/g" \
	-e "s/Commando-[A-Za-z0-9-]+-[0-9]{6}\.x86_64/$binary/g" \
	-e "s|version <code>[^<]*</code> du [^<]*|version <code>$commit</code> du $day $month $year|" \
	-e "s/(\.tar\.gz · )[0-9]+ Mo/\1$size Mo/" \
	-e "s/(archive de )[0-9]+ Mo/\1$size Mo/" \
	"$page"

# Tout doit avoir pris : sinon la page ne correspond plus au gabarit attendu.
for expected in "downloads/$name" "$binary" "<code>$commit</code> du $day $month $year" "· $size Mo" "archive de $size Mo"; do
	if ! grep -qF -- "$expected" "$page"; then
		echo "Attention : « $expected » absent de index.html après la mise à jour." >&2
		exit 1
	fi
done
echo "Site mis à jour : $name ($size Mo), version $commit du $day $month $year."

# --- Commit du site -------------------------------------------------------------
# Seuls les deux fichiers que ce script modifie ; le reste du dossier de
# travail du site n'est pas touché.
if git -C "$SITE" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
	git -C "$SITE" add index.html
	git -C "$SITE" add downloads/SHA256SUMS
	if git -C "$SITE" diff --cached --quiet -- index.html downloads/SHA256SUMS; then
		echo "Dépôt du site : rien à commiter."
	else
		git -C "$SITE" commit -q -m "Jeu : version $commit du $day $month $year" -- index.html downloads/SHA256SUMS
		echo "Dépôt du site : commit $(git -C "$SITE" rev-parse --short HEAD) (non poussé)."
	fi
fi
