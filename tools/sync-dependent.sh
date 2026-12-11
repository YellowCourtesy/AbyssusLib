#!/usr/bin/env bash
# Keeps a mod that depends on AbyssusLib in sync with AbyssusLib.
#
# The workflow .github/workflows/sync-rules.yml of each such mod downloads
# this script from the main branch of AbyssusLib and runs it in the root of
# the mod, one time each day. The script does not build. It stages the
# changes (git add); the workflow commits and pushes them.
#
# From the main branch of AbyssusLib:
#   - CLAUDE.md (the rules). The local rules of the mod stay.
#   - The "My Other Mods" section of README.md: the list between the markers
#     <!-- abyssus-mods:start --> and <!-- abyssus-mods:end --> in the README
#     of AbyssusLib, without the line of this mod itself.
# From the newest release tag vX.Y.Z of AbyssusLib (never an older version
# than the copy that the mod has):
#   - src/Abyssus/API.h (the header copy).
#   - The CommonLibSSE-NG version (the commit of lib/commonlibsse-ng).
#   - The vcpkg baseline and the shared dependencies of
#     tools/shared-vcpkg.json in vcpkg.json. Other dependencies of the mod
#     stay.
#
# Needs: bash, git, curl, jq. Environment: GITHUB_REPOSITORY (owner/name of
# the mod; GitHub Actions sets it). For a test only: ABYSSUS_REPO_URL and
# ABYSSUS_RAW_URL replace the addresses of AbyssusLib.

set -euo pipefail

repo_url="${ABYSSUS_REPO_URL:-https://github.com/YellowCourtesy/AbyssusLib}"
raw_url="${ABYSSUS_RAW_URL:-https://raw.githubusercontent.com/YellowCourtesy/AbyssusLib}"
self="${GITHUB_REPOSITORY:-}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# 1. Rules. The rules of this repository only, between the lines
# <!-- local-rules:start --> and <!-- local-rules:end --> of its CLAUDE.md,
# stay at the end of the new file.
lstart='<!-- local-rules:start -->'
lend='<!-- local-rules:end -->'
if [ -f CLAUDE.md ] && grep -qxF "$lstart" CLAUDE.md && grep -qxF "$lend" CLAUDE.md; then
	awk -v s="$lstart" -v e="$lend" '$0==s{f=1} f{print} $0==e{f=0}' CLAUDE.md > "$work/local-rules.md"
fi
curl -fsSL "$raw_url/main/CLAUDE.md" -o CLAUDE.md
if [ -s "$work/local-rules.md" ]; then
	{ echo; cat "$work/local-rules.md"; } >> CLAUDE.md
fi
git add CLAUDE.md

# 2. My Other Mods.
curl -fsSL "$raw_url/main/README.md" -o "$work/abyssus-readme.md"
start='<!-- abyssus-mods:start -->'
end='<!-- abyssus-mods:end -->'
list="$(awk -v s="$start" -v e="$end" '$0==e{f=0} f{print} $0==s{f=1}' "$work/abyssus-readme.md")"
if [ -z "$list" ]; then
	echo "The README of AbyssusLib has no mod list: My Other Mods is not changed."
elif [ -f README.md ]; then
	{
		echo "$start"
		echo "- [AbyssusLib](https://github.com/YellowCourtesy/AbyssusLib): shared on-screen notes, status lines and windows for SKSE plugins."
		if [ -n "$self" ]; then
			echo "$list" | grep -viF "github.com/$self)" || true
		else
			echo "$list"
		fi
		echo "$end"
	} > "$work/section.md"
	if grep -qxF "$start" README.md && grep -qxF "$end" README.md; then
		awk -v s="$start" -v e="$end" -v f="$work/section.md" '
			$0==s { while ((getline line < f) > 0) print line; skip=1; next }
			$0==e { skip=0; next }
			!skip { print }' README.md > "$work/readme.md"
		cat "$work/readme.md" > README.md
	else
		{
			printf '\n## My Other Mods\n\n'
			cat "$work/section.md"
		} >> README.md
	fi
	git add README.md
fi

# 3. Header, CommonLibSSE-NG version and vcpkg: from the newest release tag.
header="src/Abyssus/API.h"
tag="$(git ls-remote --tags --refs "$repo_url" 'v*' | sed 's#.*refs/tags/##' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -n 1 || true)"
if [ -z "$tag" ]; then
	echo "AbyssusLib has no release tag: the header, CommonLibSSE-NG and vcpkg are not changed."
	exit 0
fi
newest="${tag#v}"
current="$(sed -nE 's#^// From AbyssusLib ([0-9]+\.[0-9]+\.[0-9]+).*#\1#p' "$header" 2>/dev/null | head -n 1 || true)"
if [ -n "$current" ] && [ "$(printf '%s\n%s\n' "$current" "$newest" | sort -V | tail -n 1)" != "$newest" ]; then
	echo "The header copy ($current) is newer than the newest tag ($tag): no change."
	exit 0
fi

git -c advice.detachedHead=false clone -q --depth 1 --branch "$tag" "$repo_url" "$work/abyssus"
mkdir -p "$(dirname "$header")"
cp "$work/abyssus/include/Abyssus/API.h" "$header"
git add "$header"
echo "Header: AbyssusLib $newest."

pin="$(git -C "$work/abyssus" ls-tree HEAD lib/commonlibsse-ng | awk '{print $3}')"
if [ -n "$pin" ] && git ls-files --stage lib/commonlibsse-ng | grep -q '^160000'; then
	git update-index --cacheinfo "160000,$pin,lib/commonlibsse-ng"
	echo "CommonLibSSE-NG: $pin (the commit of AbyssusLib $newest)."
fi

shared="$work/abyssus/tools/shared-vcpkg.json"
if [ -f "$shared" ] && [ -f vcpkg.json ]; then
	indent=()
	if head -n 2 vcpkg.json | grep -q $'^\t'; then indent=(--tab); fi
	jq "${indent[@]}" --slurpfile s "$shared" '
		def name: if type == "string" then . else .name end;
		($s[0]) as $shared
		| .["builtin-baseline"] = $shared["builtin-baseline"]
		| .dependencies = (
			[ .dependencies[] as $d
			  | ([ $shared.dependencies[] | select(name == ($d | name)) ] | first) // $d ]
			+ [ $shared.dependencies[] as $n
			    | select([ .dependencies[] | name ] | index($n | name) | not)
			    | $n ])' vcpkg.json > "$work/vcpkg.json"
	cat "$work/vcpkg.json" > vcpkg.json
	git add vcpkg.json
	echo "vcpkg.json: baseline and shared dependencies of AbyssusLib $newest."
fi
