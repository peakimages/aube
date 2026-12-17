#!/usr/bin/env bash
set -euo pipefail

OPTION="$*"
REPOSITORY=aubepkg/aube
IDENTITY="^https://github\\.com/$REPOSITORY/\\.github/workflows/[^/@]+@refs/heads/main$"
ISSUER=https://token.actions.githubusercontent.com
# https://github.com/sigstore/cosign/releases/tag/v3.1.4
COSIGN=ghcr.io/sigstore/cosign/cosign:v3.1.4
VERSION_FILE=release.json
CHANGE_DIRECTORY=.changes
WORK_DIR="$(mktemp -d)"

BOLD=$'\033[1m' BLUE=$'\033[34m' GREEN=$'\033[32m' RED=$'\033[31m' RESET=$'\033[0m'

info() { printf '  %sℹ%s %s\n' "$BLUE" "$RESET" "$*"; }
ok() { printf '  %s✔%s %s\n' "$GREEN" "$RESET" "$*"; }
die() {
	printf '  %s✖%s %s\n' "$RED" "$RESET" "$*" >&2
	exit 1
}

cd "$(dirname "$0")/.."
trap 'rm -rf "$WORK_DIR"' EXIT

main() {
	[[ "$OPTION" =~ ^(--pull-request)?$ ]] || die "'$OPTION' is not an option, expected --pull-request or none"
	docker info > /dev/null 2>&1 || die "docker is not running"
	read_newest_release
	compare_with_pinned
	download_release
	verify_signatures
	write_upstream_json
	verify_archives
	update_dockerfile
	check_dependencies
	check_unreleased
	link_release_notes
	write_notes
	update_version
	update_changelog
	open_pull_request
}

read_newest_release() {
	version="$(gh api "repos/$REPOSITORY/releases/latest" --jq '.tag_name | ltrimstr("v")')"
	[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "the latest release of $REPOSITORY is '$version', expected major.minor.patch"
	releases="$(gh api "repos/$REPOSITORY/releases?per_page=100" --jq '.[] | select((.draft or .prerelease) | not) | .tag_name' \
		| sed -nE 's/^v([0-9]+\.[0-9]+\.[0-9]+)$/\1/p')"
}

compare_with_pinned() {
	pinned="$(jq -r '.aube.latest.version // empty' src/upstream.json)"
	bump="none" update=""
	if [ "$version" = "$pinned" ]; then
		ok "aube $BOLD$pinned$RESET is pinned and the newest release on GitHub"
		return
	fi
	info "GitHub lists aube $BOLD$version$RESET, ${pinned:-no version} is pinned"
	update="aube $version"
}

download_release() {
	local arch
	[ "$version" != "$pinned" ] || return 0
	fetch "$WORK_DIR/packslip.sigstore.json" packslip.sigstore.json
	for arch in x86_64 aarch64; do
		fetch "$WORK_DIR/$(archive "$arch")" "$(archive "$arch")"
	done
	ok "downloaded the signed manifest and the archives for linux/amd64 and linux/arm64"
}

verify_signatures() {
	local arch described
	[ "$version" != "$pinned" ] || return 0
	for arch in x86_64 aarch64; do
		docker run --rm --user "$(id -u):$(id -g)" -e HOME=/mnt -v "$WORK_DIR:/mnt" -w /mnt "$COSIGN" verify-blob-attestation "$(archive "$arch")" \
			--bundle packslip.sigstore.json --type https://packslip.dev/release/v1 \
			--certificate-identity-regexp "$IDENTITY" --certificate-oidc-issuer "$ISSUER" > /dev/null 2>&1 \
			|| die "$(archive "$arch") is not signed by a workflow on the main branch of $REPOSITORY"
	done
	jq -r '.dsseEnvelope.payload | @base64d' "$WORK_DIR/packslip.sigstore.json" > "$WORK_DIR/statement.json"
	described="$(jq -r .predicate.version "$WORK_DIR/statement.json")"
	[ "$described" = "$version" ] || die "the signed manifest describes aube $described, expected $version"
	ok "both archives are in the manifest signed by a workflow on the main branch of $REPOSITORY"
}

write_upstream_json() {
	[ "$version" != "$pinned" ] || return 0
	jq --tab --arg version "$version" --slurpfile statement "$WORK_DIR/statement.json" '
		def pin($arch): $statement[0] as $signed
			| ($signed.predicate.artifacts[] | select(.os == "linux" and .libc == "musl" and .arch == $arch)) as $artifact
			| {url: $artifact.url, size: $artifact.size, sha256: ($signed.subject[] | select(.name == $artifact.name) | .digest.sha256)};
		.aube.latest = {$version, commit: $statement[0].predicate.source.commit, platforms: {"linux/amd64": pin("x86_64"), "linux/arm64": pin("aarch64")}}' src/upstream.json > "$WORK_DIR/upstream.json"
	cp "$WORK_DIR/upstream.json" src/upstream.json
	ok "src/upstream.json pins $BOLD$version$RESET with url, size and SHA-256 per platform from the signed manifest"
}

verify_archives() {
	local platform
	[ "$version" != "$pinned" ] || return 0
	for platform in linux/amd64:x86_64 linux/arm64:aarch64; do
		mkdir -p "$WORK_DIR/${platform%:*}"
		cp src/verify.sh "$WORK_DIR/${platform%:*}"
		cp "$WORK_DIR/$(archive "${platform#*:}")" "$WORK_DIR/${platform%:*}/aube.tar.gz"
		jq --arg platform "${platform%:*}" '.aube.latest.platforms[$platform]' src/upstream.json > "$WORK_DIR/${platform%:*}/aube.json"
		AUBE_VERSION="$version" TARGETPLATFORM="${platform%:*}" sh "$WORK_DIR/${platform%:*}/verify.sh" > /dev/null
	done
	ok "src/verify.sh accepts the downloads for linux/amd64 and linux/arm64 against the new pin"
}

update_dockerfile() {
	[ "$version" != "$pinned" ] || return 0
	sed -E "s|^ARG AUBE_VERSION=.*|ARG AUBE_VERSION=$version|" src/Dockerfile > "$WORK_DIR/Dockerfile"
	cp "$WORK_DIR/Dockerfile" src/Dockerfile
	ok "src/Dockerfile sets AUBE_VERSION $BOLD$version$RESET"
}

check_dependencies() {
	UPDATES_FILE="$WORK_DIR/updates.tsv" scripts/check-dependencies.sh
	[ -s "$WORK_DIR/updates.tsv" ] || [ "$version" != "$pinned" ] || exit 0
	[ -s "$WORK_DIR/updates.tsv" ] || return 0
	dependencies="$(awk -F '\t' '!seen[$2]++ { names[++count] = $2 }
		END { if (count > 3) print count " dependencies"; else for (i = 1; i <= count; i++) printf "%s%s", names[i], (i == count ? "\n" : (i == count - 1 ? " and " : ", ")) }' "$WORK_DIR/updates.tsv")"
	bump="patch"
	! grep -q '^minor' "$WORK_DIR/updates.tsv" || bump="minor"
	update="${update:+$update with }$dependencies"
}

check_unreleased() {
	local current count
	current="$(git branch --show-current)"
	image_version="$(jq -r .stable.image "$VERSION_FILE")"
	new_image_version=
	if [[ "$current" =~ ^(next|release/v[0-9]+\.[0-9]+)$ ]]; then
		info "$current publishes prereleases only, the next one ships $update"
	elif [ "$image_version" = 0.0.0 ]; then
		info "$VERSION_FILE sets 0.0.0, the first release ships $update"
	else
		count="$(git ls-files "$CHANGE_DIRECTORY" | grep -c '\.md$' || true)"
		[ "$count" = 0 ] || die "$count change file(s) in $CHANGE_DIRECTORY/ would ship with $update, release them first with scripts/release.sh"
		new_image_version="$(next_version "$image_version" "$bump")"
	fi
}

link_release_notes() {
	local skipped release
	[ "$version" != "$pinned" ] || return 0
	skipped="$(printf '%s\n' "$releases" "$pinned" "$version" | sort -Vu | awk -v from="$pinned" -v to="$version" '$0 == to { done = 1 } on && !done; $0 == from { on = 1 }')"
	if [ -z "$skipped" ]; then
		notes="its [release notes]($(notes_url "$version"))"
		return
	fi
	notes="the release notes of "
	for release in $skipped; do
		notes+="[v$release]($(notes_url "$release")), "
	done
	notes="${notes%, } and [v$version]($(notes_url "$version"))"
}

write_notes() {
	{
		printf '### Changed\n\n'
		[ "$version" = "$pinned" ] || printf -- '- aube from v%s to v%s, see %s\n' "$pinned" "$version" "$notes"
		cut -f 3 "$WORK_DIR/updates.tsv" | sed 's/^/- /'
	} > "$WORK_DIR/notes.md"
}

update_version() {
	[ -n "$new_image_version" ] || return 0
	[ "$new_image_version" != "$image_version" ] || return 0
	jq --tab --arg version "$new_image_version" '.stable.image = $version' "$VERSION_FILE" > "$WORK_DIR/release.json"
	cp "$WORK_DIR/release.json" "$VERSION_FILE"
	ok "$VERSION_FILE sets the stable version $image_version → $BOLD$new_image_version$RESET"
}

update_changelog() {
	local tag
	[ -n "$new_image_version" ] || return 0
	tag="v$version-v$new_image_version"
	awk -v heading="## [$tag] - $(date +%Y-%m-%d)" -v notes="$WORK_DIR/notes.md" '
		/^## \[v/ && !added {
			print heading "\n"
			while ((getline line < notes) > 0) print line
			print ""
			added = 1
		}
		1
	' CHANGELOG.md > "$WORK_DIR/CHANGELOG.md"
	cp "$WORK_DIR/CHANGELOG.md" CHANGELOG.md
	ok "CHANGELOG.md lists $update under $BOLD## [$tag]$RESET"
}

open_pull_request() {
	local title branch base
	if [ "$version" != "$pinned" ]; then
		title="feat(release): bump aube version to v$version" branch="feat/aube-v$version"
	else
		title="build(image): bump $dependencies" branch="build/update-image-dependencies"
	fi
	{
		cat "$WORK_DIR/notes.md"
		[ -z "$new_image_version" ] || printf '\nThe merge publishes v%s-v%s.\n' "$version" "$new_image_version"
		printf '\n> [!IMPORTANT]\n> Squash merge this PR to keep the commit history clean.\n'
	} > "$WORK_DIR/body.md"
	base="$(git branch --show-current)"
	[ "$base" = main ] || branch="$branch-${base//\//-}"
	if [ "$OPTION" != --pull-request ]; then
		info "--pull-request opens $title from $branch, or updates its pull request"
		return
	fi
	gh auth setup-git
	git switch --quiet --create "$branch"
	git -c user.name="github-actions[bot]" -c user.email="41898282+github-actions[bot]@users.noreply.github.com" commit --all --quiet --message "$title"
	push_pull_request
}

# Every update has one branch, the bot force pushes it onto the newest state of its base and of the dependencies until its
# pull request is merged. A pull request with a commit of someone else is left as it is, a closed one stays closed until
# the update changes
push_pull_request() {
	local tip pr=""
	if git fetch --quiet --no-tags --depth=1 origin "+refs/heads/$branch:refs/remotes/origin/$branch" 2> /dev/null; then
		tip="$(git rev-parse "origin/$branch")"
		pr="$(gh pr list --head "$branch" --base "$base" --state open --json url --jq '.[0].url // empty')"
		if same_update "$tip"; then
			ok "$branch has $title on the newest $base already${pr:+, $pr is open}"
			return
		fi
		if [ -n "$pr" ] && [ "$(gh pr view "$pr" --json commits --jq '.commits | length')" != 1 ]; then
			info "$pr has a commit of someone else, it is left as it is"
			return
		fi
		git push --quiet --force-with-lease="refs/heads/$branch:$tip" origin "$branch"
	else
		git push --quiet --set-upstream origin "$branch"
	fi
	if [ -n "$pr" ]; then
		gh pr edit "$pr" --title "$title" --body-file "$WORK_DIR/body.md" > /dev/null
		ok "$BOLD$pr$RESET has $title on the newest $base now"
	else
		pr="$(gh pr create --base "$base" --head "$branch" --title "$title" --label bot/upstream --body-file "$WORK_DIR/body.md")"
		ok "$BOLD$pr$RESET opens $title"
	fi
	close_superseded "$pr"
}

# The update includes the changes of every other open pull request of the bot, a closed pull request can restore its branch
close_superseded() {
	local open_pr
	for open_pr in $(gh pr list --label bot/upstream --base "$base" --json url --jq '.[].url'); do
		[ "$open_pr" = "$1" ] || gh pr close "$open_pr" --delete-branch --comment "Superseded by $1"
	done
}

# The date of the CHANGELOG.md heading changes every day, the update does not
same_update() {
	git diff --quiet "$1" HEAD -- . ':(exclude)CHANGELOG.md' \
		&& [ "$(git show "$1:CHANGELOG.md" | undated)" = "$(undated < CHANGELOG.md)" ]
}

undated() { sed -E 's/^(## \[v[^]]+\]) - [0-9]{4}-[0-9]{2}-[0-9]{2}$/\1/'; }

next_version() {
	local major minor patch
	IFS=. read -r major minor patch <<< "$1"
	case "$2" in
		none) echo "$1" ;;
		patch) echo "$major.$minor.$((patch + 1))" ;;
		minor) echo "$major.$((minor + 1)).0" ;;
	esac
}

notes_url() { echo "https://github.com/$REPOSITORY/releases/tag/v$1"; }

fetch() {
	curl --proto '=https' --proto-redir '=https' --tlsv1.2 -sSfL --retry 3 -o "$1" "https://github.com/$REPOSITORY/releases/download/v$version/$2"
}

archive() {
	echo "aube-v$version-$1-unknown-linux-musl.tar.gz"
}

main
