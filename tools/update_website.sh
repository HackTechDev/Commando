#!/usr/bin/env bash
# Met à jour le site web du jeu avec des archives exportées (Linux .tar.gz,
# Windows .zip) : copie chaque archive dans downloads/ (l'ancienne de la même
# plateforme est retirée), refait SHA256SUMS, et remplace dans index.html le
# nom de l'archive, celui de l'exécutable, la version (commit), la date et la
# taille. Si le site est un dépôt git, la page et l'empreinte sont commitées
# (sans rien pousser) ; les archives, elles, ne sont pas suivies.
#
# Usage :
#   ./tools/update_website.sh                  prend les archives Linux et Windows les plus récentes de build/
#   ./tools/update_website.sh <archive>...     prend ces archives
#
# Le site est cherché dans la variable COMMANDO_WEBSITE, sinon dans
# ../Commando_website à côté du projet. `export_linux.sh` et
# `export_windows.sh` appellent ce script après chaque export.

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SITE="${COMMANDO_WEBSITE:-$PROJECT_DIR/../Commando_website}"
MONTHS=(janvier février mars avril mai juin juillet août septembre octobre novembre décembre)

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
	sed -n '2,16p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
	exit 0
fi

archives=("$@")
if [[ ${#archives[@]} -eq 0 ]]; then
	for pattern in "Commando-linux-*.tar.gz" "Commando-windows-*.zip"; do
		latest="$(ls -t "$PROJECT_DIR"/build/$pattern 2>/dev/null | head -n 1 || true)"
		[[ -n "$latest" ]] && archives+=("$latest")
	done
fi
if [[ ${#archives[@]} -eq 0 ]]; then
	echo "Archive introuvable : lancez d'abord ./tools/export_linux.sh --archive ou ./tools/export_windows.sh --archive" >&2
	exit 1
fi
page="$SITE/index.html"
if [[ ! -f "$page" ]]; then
	echo "Site introuvable : $page (indiquez-le par COMMANDO_WEBSITE)" >&2
	exit 1
fi
mkdir -p "$SITE/downloads"
versions=()

## Met la page et downloads/ à jour avec l'archive $1.
update_archive() {
	local archive="$1"
	if [[ ! -f "$archive" ]]; then
		echo "Archive introuvable : $archive" >&2
		exit 1
	fi
	# « Commando-linux-<commit>-<AAMMJJ>.tar.gz » ou « Commando-windows-<commit>-<AAMMJJ>.zip »
	local name platform label ext binary_ext
	name="$(basename "$archive")"
	if [[ "$name" =~ ^Commando-linux-(.+)-([0-9]{2})([0-9]{2})([0-9]{2})\.tar\.gz$ ]]; then
		platform=linux; label=Linux; ext='tar\.gz'; binary_ext='x86_64'
	elif [[ "$name" =~ ^Commando-windows-(.+)-([0-9]{2})([0-9]{2})([0-9]{2})\.zip$ ]]; then
		platform=windows; label=Windows; ext='zip'; binary_ext='exe'
	else
		echo "Nom d'archive inattendu : $name (attendu : Commando-linux-<commit>-<AAMMJJ>.tar.gz ou Commando-windows-<commit>-<AAMMJJ>.zip)" >&2
		exit 1
	fi
	local commit="${BASH_REMATCH[1]}"
	local year="20${BASH_REMATCH[2]}"
	local month="${MONTHS[$((10#${BASH_REMATCH[3]} - 1))]}"
	local day="$((10#${BASH_REMATCH[4]}))"
	[[ "$day" == "1" ]] && day="1er"
	local binary
	if [[ $platform == linux ]]; then
		binary="$(tar -tzf "$archive" | grep -E '\.x86_64$' | head -n 1 | xargs -r basename)"
	else
		binary="$(unzip -Z1 "$archive" | grep -E '\.exe$' | head -n 1 | xargs -r basename)"
	fi
	if [[ -z "$binary" ]]; then
		echo "Pas d'exécutable .$binary_ext dans $name" >&2
		exit 1
	fi
	local size="$(( ($(stat -c %s "$archive") + 500000) / 1000000 ))"

	# Archive : l'ancienne de la même plateforme est retirée.
	for old in "$SITE"/downloads/Commando-$platform-*; do
		[[ -e "$old" && "$(basename "$old")" != "$name" ]] && rm -f "$old"
	done
	cp "$archive" "$SITE/downloads/$name"

	# Page : version et taille sur la ligne du fichier de cette plateforme.
	sed -E -i \
		-e "s/Commando-$platform-[A-Za-z0-9-]+-[0-9]{6}\.$ext/$name/g" \
		-e "s/Commando-[A-Za-z0-9-]+-[0-9]{6}\.$binary_ext/$binary/g" \
		-e "/Commando-$platform-[A-Za-z0-9-]+\.$ext · /s|version <code>[^<]*</code> du [^<]*|version <code>$commit</code> du $day $month $year|" \
		-e "s/(\.$ext · )[0-9]+ Mo/\1$size Mo/" \
		-e "s/(archive $label de )[0-9]+ Mo/\1$size Mo/" \
		"$page"

	# Tout doit avoir pris : sinon la page ne correspond plus au gabarit attendu.
	for expected in "downloads/$name" "$binary" "$name · $size Mo<br>version <code>$commit</code> du $day $month $year" "archive $label de $size Mo"; do
		if ! grep -qF -- "$expected" "$page"; then
			echo "Attention : « $expected » absent de index.html après la mise à jour." >&2
			exit 1
		fi
	done
	echo "Site mis à jour : $name ($size Mo), version $commit du $day $month $year."
	versions+=("$label $commit du $day $month $year")
}

for archive in "${archives[@]}"; do
	update_archive "$archive"
done

# Empreintes de toutes les archives présentes.
shopt -s nullglob
(cd "$SITE/downloads" && files=(Commando-*.tar.gz Commando-*.zip) && sha256sum "${files[@]}" > SHA256SUMS)
shopt -u nullglob
summary="$(IFS=,; echo "${versions[*]}" | sed 's/,/, /g')"

# --- Commit du site -------------------------------------------------------------
# Seuls les deux fichiers que ce script modifie ; le reste du dossier de
# travail du site n'est pas touché.
if git -C "$SITE" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
	git -C "$SITE" add index.html
	git -C "$SITE" add downloads/SHA256SUMS
	if git -C "$SITE" diff --cached --quiet -- index.html downloads/SHA256SUMS; then
		echo "Dépôt du site : rien à commiter."
	else
		git -C "$SITE" commit -q -m "Jeu : $summary" -- index.html downloads/SHA256SUMS
		echo "Dépôt du site : commit $(git -C "$SITE" rev-parse --short HEAD) (non poussé)."
	fi
fi
