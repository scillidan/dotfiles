#!/bin/sh
# Vicinae pkg manager (sh-only; use git bash on Windows).
#
#   pkgs.txt       base list: every OS runs it (one store link or author/name per line; '#' = ignored)
#   pkgs.win.txt   Windows-only extras - picked up by --win
#   pkgs.linux.txt Linux-only extras  - picked up by --linux
#   pkgs.macos.txt macOS-only extras  - picked up by --macos
#   cache/<name>.zip   downloaded bundle (kept on disk)
#   pkgs/<name>.json   metadata (package.json) of every fetched id
#
# With no OS flag nothing is installed. sync fetches the upstream info (the same as fetch) before installing.
#
# Usage:
#   pkg.sh fetch  [--win|--linux|--macos]   fetch upstream info + bundles of the chosen lists
#   pkg.sh list   [--win|--linux|--macos]   fetched pkgs + the upstream's own platforms field
#   pkg.sh sync   [--win|--linux|--macos]   fetch the chosen lists, then install them
#   pkg.sh remove <name>... [--win|--linux|--macos]   uninstall + drop from the lists
#   --from <file>...  read extra plain-text lists from anywhere (excluded from every write; not pruned)
set -eu
cd "$(dirname "$0")"
API="https://api.vicinae.com/v1/store"

die() {
	echo "$*" >&2
	exit 1
}

# --from a.txt b.txt (and --from=x.txt) -> EXTRA_LISTS; excluded from writes and from the prune, so
# the base lists can't be confused with their own data
take_extra() {
	EXTRA_LISTS=""
	extra_seen=""
	for arg in "$@"; do
		case "$arg" in
		--from=*) EXTRA_LISTS="$EXTRA_LISTS ${arg#--from=}" ;;
		*) [ -z "$extra_seen" ] || EXTRA_LISTS="$EXTRA_LISTS $arg" ;;
		esac
		if [ "$arg" = "--from" ]; then
			extra_seen=yes
		elif [ -n "$extra_seen" ]; then
			extra_seen=""
		fi
	done
	for src in $EXTRA_LISTS; do
		[ -f "$src" ] || die "list not found: $src"
	done
}

os_flag() { # "$@" -> FLAG = --win|--linux|--macos or empty; --all is gone for good
	for a in "$@"; do
		case "$a" in
		--all) die '--all is gone: name the OS (--win / --linux / --macos)' ;;
		--win | --linux | --macos)
			[ -z "${FLAG:-}" ] || die "one OS flag at a time: $FLAG $a"
			FLAG="$a"
			;;
		esac
	done
	FLAG="${FLAG:-}"
}

# FLAG (+FLAG_OS) -> the files that decide what this run installs: pkgs.txt plus that OS's extras
pick_lists() {
	case "${FLAG:-}" in
	--win)
		FLAG_OS=win
		FLAG_NAME=Windows
		;;
	--linux)
		FLAG_OS=linux
		FLAG_NAME=Linux
		;;
	--macos)
		FLAG_OS=macos
		FLAG_NAME=macOS
		;;
	*)
		FLAG_OS=""
		FLAG_NAME=""
		;;
	esac
	LISTS=""
	if [ -f pkgs.txt ]; then
		LISTS="pkgs.txt"
	fi
	if [ -n "$FLAG_OS" ] && [ -f "pkgs.$FLAG_OS.txt" ]; then
		LISTS="$LISTS pkgs.$FLAG_OS.txt"
	fi
	for extra in $EXTRA_LISTS; do
		LISTS="$LISTS $extra"
	done
	LISTS="${LISTS# }"
	if [ -z "$LISTS" ]; then
		if [ -n "$FLAG_OS" ]; then
			die "no list for $FLAG_NAME: neither pkgs.txt nor pkgs.$FLAG_OS.txt exists"
		fi
		die 'no list: create pkgs.txt or pass --from <file>'
	fi
}

each_link() { # the chosen lists, one entry per line
	for src in $LISTS; do
		grep -vE '^[[:space:]]*(#|$)' "$src" | tr -d '\r' | while read -r l || [ -n "$l" ]; do echo "$l"; done
	done | awk '!seen[$0]++'
}

list_ids() { # stdin: list lines -> author/name ids on one line
	while read -r l || [ -n "$l" ]; do norm_id "$l"; done | tr '\n' ' '
}

norm_id() { # store page URL / api URL / author/name -> author/name (pure shell: called for every entry)
	norm="$1"
	while [ "${norm%$'\r'}" != "$norm" ]; do
		norm="${norm%$'\r'}"
	done
	case "$norm" in
		https://www.vicinae.com/extensions/*) norm="${norm#https://www.vicinae.com/extensions/}" ;;
		http://www.vicinae.com/extensions/*) norm="${norm#http://www.vicinae.com/extensions/}" ;;
		https://vicinae.com/extensions/*) norm="${norm#https://vicinae.com/extensions/}" ;;
		http://vicinae.com/extensions/*) norm="${norm#http://vicinae.com/extensions/}" ;;
		https://api.vicinae.com/v1/store/*) norm="${norm#https://api.vicinae.com/v1/store/}" ;;
		http://api.vicinae.com/v1/store/*) norm="${norm#http://api.vicinae.com/v1/store/}" ;;
	esac
	case "$norm" in
		*/download) norm="${norm%/download}" ;;
	esac
	while [ "${norm%/}" != "$norm" ]; do
		norm="${norm%/}"
	done
	echo "$norm"
}

name_of() { # author/name -> name, no subprocess
	name_out="$(norm_id "$1")"
	echo "${name_out##*/}"
}

os_now() {
	case "$(uname -s)" in
	MINGW* | MSYS* | CYGWIN*) echo Windows ;;
	Linux) echo Linux ;;
	Darwin) echo macOS ;;
	*) echo ;;
	esac
}

ext_dir_for() { # $1 = target OS -> that OS's Vicinae extension dir (EXT_DIR overrides: tests, odd layouts)
	if [ -n "${EXT_DIR:-}" ]; then
		echo "$EXT_DIR"
		return 0
	fi
	ext_dir="${XDG_DATA_HOME:-$HOME/.local/share}/vicinae/extensions"
	if [ "$1" = Windows ] && [ -n "$LOCALAPPDATA" ] && command -v cygpath >/dev/null 2>&1; then
		ext_dir="$(cygpath -u "$LOCALAPPDATA/vicinae/data/extensions")"
	fi
	echo "$ext_dir"
}

in_list() { # $1 = word, $2 = space separated list -> 0 if listed
	case "$2" in
	*"$1"*) return 0 ;; # plain substring: word-boundary tricks and word loops both misfire in this shell
	*) return 1 ;;
	esac
}

platforms_of() { # $1 = author/name -> the upstream platforms field, verbatim; empty = the upstream declares none
	# this is what the bundle's package.json says, quoted as-is (bang/game-launcher declare nothing,
	# while scryfall declares Linux but runs on Windows, so it is a hint, never a verdict)
	page_file="pkgs/.$(name_of "$1").page"
	if [ ! -f "$page_file" ]; then
		return 0 # no page cached: nothing to claim
	fi
	raw="$(grep -o 'platforms[\\":]*\[[^]]*\]' "$page_file" | head -n1)"
	case "$raw" in
	*'[]'*) return 0 ;; # store declares nothing: leave the column empty
	esac
	# \":[\"linux\",\"macos\"] -> [linux, macos] (sed, not awk: awk here drops -F)
	printf '%s\n' "$raw" | sed -e 's/^.*\[//' -e 's/\].*$//' -e 's/\\"//g' -e 's/"//g' -e 's/,/ /g'
}

sync_page() { # $1 = author/name -> cache its store page, so the platforms column is the store's, not a guess
	# a missing page just means "upstream platforms unknown": the download itself must not fail on it
	page_file="pkgs/.$(name_of "$1").page"
	if [ -s "$page_file" ]; then
		return 0
	fi
	page_url="https://www.vicinae.com/extensions/$(norm_id "$1")"
	if curl -fsSL "$page_url" -o "$page_file.part"; then
		mv -f "$page_file.part" "$page_file"
		echo "  page: $page_url" >&2
	else
		rm -f "$page_file.part"
		echo "  WARNING: store page unavailable: $page_url (upstream platforms unknown)" >&2
		return 1
	fi
}

fetch_one() { # $1 = author/name; prints progress on stderr
	fetch_id="$(norm_id "$1")"
	case "$fetch_id" in
	?*/?*) ;;
	*)
		echo "  FAILED (bad id: $fetch_id)" >&2
		return 1
		;;
	esac
	name="${fetch_id##*/}"
	echo "fetch: $fetch_id" >&2
	rm -f "pkgs/$name.page"
	sync_page "$fetch_id" || true
	# a loop variable set before the loop wins in this shell; don't name anything after `name`/`n`
	cache_zip="cache/$name.zip"
	if ! curl -fsSL "$API/$fetch_id/download" -o "$cache_zip.part"; then
		rm -f "$cache_zip.part"
		echo "  FAILED (old cache kept if any)" >&2
		return 1
	fi
	mv -f "$cache_zip.part" "$cache_zip"                     # a killed download never leaves a half-written bundle
	meta="$(unzip -p "$cache_zip" '*/package.json' || true)" # no `if !`: this shell inverts $?-carrying commands inside a function
	if [ -z "$meta" ]; then
		rm -f "$cache_zip" "pkgs/$name.json" # corrupt bundle: keep no half-written data
		echo "  FAILED (corrupt bundle)" >&2
		return 1
	fi
	printf '%s' "$meta" >"pkgs/$name.json"
}

guard_id() { # refuses names the prune loops must never act on
	case "$1" in
	'' | . | .. | */* | *\\*) return 1 ;;
	esac
	return 0
}

id_of() { # cache/foo.zip, pkgs/foo.json, pkgs/.foo.page -> foo (pure shell)
	id_base="${1##*/}"
	id_base="${id_base#.}"
	echo "${id_base%%.*}"
}

stamp_get() { # $1 = stamp file -> its contents ("" when the file is missing)
	if [ ! -f "$1" ]; then
		return 0
	fi
	cat "$1"
}

upstream_stamp() { # $1 = author/name -> the store's updatedAt ("" when the API is down)
	# one small API call instead of a bundle download; 404 means the id is wrong, keep it visible
	curl -fsSL "$API/$(norm_id "$1")" -o "pkgs/.$(name_of "$1").api.tmp" || {
		rm -f "pkgs/.$(name_of "$1").api.tmp"
		return 0
	}
	grep -o '"updatedAt":"[^"]*"' "pkgs/.$(name_of "$1").api.tmp" | head -n1 | cut -d'"' -f4
	rm -f "pkgs/.$(name_of "$1").api.tmp"
}

size_of() { # $1 = id -> cached bundle size (0 when missing)
	if [ ! -f "cache/$1.zip" ]; then
		echo 0
		return 0
	fi
	wc -c <"cache/$1.zip" | tr -d ' '
}

installed_stamp() { # $1 = id -> the stamp the installed copy was built from ("" if never installed)
	stamp_get "pkgs/.$1.size"
}

stale_files() { # prints every cache/pkgs file whose id is not in the chosen lists
	# one kernel-level listing per dir, then plain string matching on the names: `for` over 60+
	# paths here costs seconds (each `$()` inside a loop is a fork), and this runs every sync
	# [SHORT] `$(cat)` strips the final newline, which would glue the last entry to the next one;
	# replace newlines in place instead and keep the padding. Upgrade path: none needed, the
	# padding is what makes "*\"/$old \"*" an exact word test.
	kept=" "
	if [ -f pkgs.txt ]; then
		kept="$(printf '%s\n' "$kept" "$(cat pkgs.txt)" | tr '\n' ' ')"
	fi
	if [ -n "${FLAG_OS:-}" ] && [ -f "pkgs.$FLAG_OS.txt" ]; then
		kept="$(printf '%s\n' "$kept" "$(cat "pkgs.$FLAG_OS.txt")" | tr '\n' ' ')"
	fi
	# --from lists are read-only hints from outside the repo, never pruned
	for src in $EXTRA_LISTS; do
		kept="$(printf '%s\n' "$kept" "$(cat "$src")" | tr '\n' ' ')"
	done
	kept="$kept "
	# the two listings are captured once here, not inside the loop
	_glob_stale_words "$kept" cache $(ls -A cache 2>/dev/null)
	_glob_stale_words "$kept" pkgs $(ls -A pkgs 2>/dev/null)
}

_glob_stale_words() { # $1 = kept list, $2 = dir, $3.. = that dir's entries
	# the only per-pkg files in cache/ and pkgs/ are <name>.zip, <name>.json and
	# .<name>.stamp|page|size|up|status; anything else there is ours and must be left alone
	gs_dir="$2"
	shift 2
	for entry in "$@"; do
		case "$entry" in
		.*.stamp | .*.page | .*.size | .*.up | .*.status)
			old="${entry#.}"
			old="${old%%.*}" ;;
		*.zip | *.json)
			old="${entry%%.*}" ;;
		*)
			continue ;;
		esac
		if [ -z "$old" ]; then
			continue
		fi
		case "$kept" in
		*"/$old "*) continue ;;     # an "author/name" entry
		*"$old "*) continue ;;      # a bare "name" entry
		esac
		echo "$gs_dir/$entry"
	done
}

prune_stale() { # drop cache/ + pkgs/ data of anything not in the chosen lists; $1 = quiet to stay silent
	for f in $(stale_files); do
		if rm -f "$f" 2>/dev/null; then
			[ "${1:-}" = quiet ] || echo "  drop stale: $f" >&2
		else
			echo "  WARNING: cannot remove $f (in use?)" >&2
		fi
	done
}

up_to_date() { # $1 = name (cache/<name>.zip) -> 0 when the cache is current AND installed for THIS OS
	up_dir="$(ext_dir_for "$FLAG_NAME")"
	if [ ! -f "cache/$1.zip" ] || [ ! -f "pkgs/.$1.page" ] || [ ! -f "$up_dir/$1/package.json" ]; then
		return 1
	fi
	if [ ! -f "pkgs/.$1.status" ]; then
		return 1
	fi
	up_all="$(cat "pkgs/.$1.status")"
	up_cached="${up_all%% *}"
	up_rest="${up_all#* }"
	up_served="${up_rest%% *}"
	if [ -z "$up_cached" ] || [ "$up_cached" != "$up_served" ]; then
		return 1
	fi
	case "$up_all" in
	*"|$FLAG_NAME|"*) return 0 ;;
	esac
	return 1
}

mtime_key() { # $@ = files -> file:mtime,... ; any edit of a list invalidates the cache key
	# no `cat | cksum`: this shell hangs on that pipe in the middle of a script
	mtime_out=""
	for mtime_f in "$@"; do
		mtime_out="$mtime_out$mtime_f:$(stat -c %Y "$mtime_f" 2>/dev/null || wc -c <"$mtime_f")"
	done
	echo "$mtime_out"
}

fetch_stamps() { # $@ = author/name -> pkgs/.<name>.up : the store's updatedAt, fetched 8 at a time
	# one small API call per pkg instead of one bundle download each; 12 serial calls took ~48s here
	stamp_n=0
	for stamp_id in "$@"; do
		stamp_n=$((stamp_n + 1))
		stamp_name="$(name_of "$stamp_id")"
		curl -fsSL "$API/$(norm_id "$stamp_id")" -o "pkgs/.$stamp_name.up.part" 2>/dev/null &
		if [ "$((stamp_n % 8))" = 0 ]; then
			wait # keep the fan-out bounded, the store is not ours to hammer
		fi
	done
	wait
	for stamp_id in $@; do
		stamp_name="$(name_of "$stamp_id")"
		if [ -s "pkgs/.$stamp_name.up.part" ]; then
			grep -o '"updatedAt":"[^"]*"' "pkgs/.$stamp_name.up.part" | head -n1 | cut -d'"' -f4 >"pkgs/.$stamp_name.up"
		else
			rm -f "pkgs/.$stamp_name.up" # API down / unknown id: fall through to a download
		fi
		rm -f "pkgs/.$stamp_name.up.part"
	done
}

fetch_all() { # $1 = ids to fetch (space separated); $2 = quiet
	mkdir -p cache pkgs
	fetch_n=0
	fetch_total=$(printf '%s\n' $1 | wc -l)
	# zero round trips when nothing changed since the last successful run: the lists' checksum is the
	# key, so editing a list is what makes the store get asked again
	fetch_key="$(mtime_key $LISTS)"
	fetch_key="$fetch_key|$(echo $1 | tr " " "-")" # ids too: a list edit changes both
	if [ "$(stamp_get cache/.fetch.key)" = "$fetch_key" ] && [ -f cache/.fetch.ok ]; then
		echo "  up to date: $fetch_total pkg(s), nothing fetched"
		prune_stale "${2:-}"
		return 0
	fi
	# one small API call per pkg (8 at a time), not one bundle download each
	fetch_stamps $1
	for fetch_id in $1; do
		fetch_n=$((fetch_n + 1))
		fetch_name="$(name_of "$fetch_id")"
		fetch_have="$(stamp_get "pkgs/.$fetch_name.stamp")"
		fetch_up="$(stamp_get "pkgs/.$fetch_name.up")"
		if [ -n "$fetch_up" ] && [ -f "cache/$fetch_name.zip" ] && [ -f "pkgs/.$fetch_name.page" ] && [ "$fetch_up" = "$fetch_have" ]; then
			echo "  [$fetch_n/$fetch_total] $fetch_name: unchanged (updated $(echo "$fetch_up" | sed 's/T.*//')), skipped"
			continue
		fi
		if [ -n "$fetch_have" ]; then
			echo "  [$fetch_n/$fetch_total] $fetch_name: updated upstream, downloading"
		else
			echo "  [$fetch_n/$fetch_total] $fetch_name: downloading"
		fi
		fetch_one "$fetch_id" || true
		if [ ! -f "pkgs/$fetch_name.json" ]; then
			continue
		fi
		if [ -z "$fetch_up" ]; then
			fetch_up="$(upstream_stamp "$fetch_id")"
		fi
		if [ -n "$fetch_up" ]; then
			printf '%s' "$fetch_up" >"pkgs/.$fetch_name.stamp"
			# a failed download must not leave "unchanged" behind: then the retry would never happen
			printf '%s' "$fetch_up" >"pkgs/.$fetch_name.up"
		fi
	done
	prune_stale "${2:-}"
	printf '%s' "$fetch_key" >cache/.fetch.key
	touch cache/.fetch.ok
}

prune_ext() { # $1 = dir, $2 = ids to keep -> remove every other extension dir there
	if [ ! -d "$1" ]; then
		return 0
	fi
	# $2 is the "author/name ..." list: compare the entry's own last segment with the dir name
	prune_keep=" $2 "
	for d in "$1"/*; do
		if [ ! -d "$d" ]; then
			continue
		fi
		old="${d##*/}"
		if prune_keep_has "$old" "$2"; then
			continue
		fi
		echo "  remove old install: $old"
		rm -rf "$d"
	done
	rm -rf "$1"/.[!.]* # half-written unpack dirs from an interrupted sync
}

prune_keep_has() { # $1 = dir name, $2 = "author/name ..." list -> shell only, no subprocess
	for prune_id in $2; do
		# the last path segment of the entry is what the extension dir is named after
		prune_tail="${prune_id##*/}"
		if [ "$prune_tail" = "$1" ]; then
			return 0
		fi
	done
	return 1
}

scalar_has() { # $1 = word, $2 = space padded list -> shell only, no subprocess
	case "$2" in
	*" $1 "*) return 0 ;;
	esac
	return 1
}

links_of() { # $@ = ids -> the matching list lines (a bare name matches any author)
	for wanted_id in "$@"; do
		short_name="$(name_of "$wanted_id")"
		each_link | while IFS= read -r l; do
			case "$(norm_id "$l")" in
			"$wanted_id") echo "$l" ;;
			*"/$short_name") echo "$l" ;;
			esac
		done
	done | awk '!seen[$0]++'
}

cmd_fetch() {
	os_flag "$@"
	take_extra "$@"
	pick_lists
	fetch_ids="$(each_link | list_ids)"
	[ -n "$(echo $fetch_ids)" ] || die "lists nothing: $(echo $LISTS)"
	fetch_all "$fetch_ids" >/dev/null
	echo "restart Vicinae to pick up meta changes"
}

cmd_list() { # [--win|--linux|--macos]
	os_flag "$@"
	take_extra "$@"
	pick_lists
	ls pkgs/ | grep -q '\.json$' || die 'nothing fetched yet - run: pkg.sh fetch --win (or another OS)'
	printf '%-24s %-20s %-10s %s\n' PKG UPSTREAM-PLATFORMS INSTALLED TITLE
	list_ids_now="$(each_link | list_ids)"
	for meta in pkgs/*.json; do
		meta_name="$(basename "$meta" .json)"
		in_list "$meta_name" "$list_ids_now" || continue # only what this run's lists ask for
		title="$(grep -o '"title":[[:space:]]*"[^"]*"' "$meta" | head -n1 | cut -d'"' -f4)"
		# off = not requested here, no = fetched but not installed for this OS
		list_state=off
		if [ -n "${FLAG_NAME:-}" ]; then
			list_state=no
			list_ext="$(ext_dir_for "$FLAG_NAME")"
			if [ -n "$list_ext" ] && [ -f "$list_ext/$meta_name/package.json" ]; then
				list_state=yes
			fi
		fi
		printf '%-24s %-20s %-10s %s\n' "$meta_name" "[$(platforms_of "$meta_name")]" "$list_state" "$title"
	done
}

cmd_sync() { # --win|--linux|--macos [<name>...]
	os_flag "$@"
	[ -n "$FLAG" ] || die 'name the OS: --win / --linux / --macos'
	take_extra "$@"
	pick_lists
	sync_ext="$(ext_dir_for "$FLAG_NAME")"
	[ -n "$sync_ext" ] || die "cannot resolve the Vicinae extensions dir for $FLAG_NAME"
	mkdir -p "$sync_ext"

	# pkg names on the command line (anything that is not a flag)
	sync_names=""
	skip_next=""
	for a in "$@"; do
		if [ -n "$skip_next" ]; then
			skip_next=""
			continue
		fi
		case "$a" in
		--*) ;;
		*) sync_names="$sync_names $a" ;;
		esac
		if [ "$a" = "--from" ]; then
			skip_next=yes
		fi
	done

	sync_kept="$(each_link | list_ids)"
	sync_ids="$sync_kept"
	if [ -n "$(echo $sync_names)" ]; then
		sync_ids=""
		for arg in $sync_names; do
			sync_lines="$(links_of "$arg")"
			[ -n "$sync_lines" ] || die "not in $(echo $LISTS): $arg"
			sync_ids="$sync_ids $(echo "$sync_lines" | list_ids)"
		done
	fi

	fetch_all "$sync_ids"      # upstream check + bundles; never skipped silently

	sync_inst=""
	sync_fresh=""
	for n in $sync_ids; do
		sync_name="$(name_of "$n")"
		# a listed pkg without a bundle keeps whatever is installed (a 503 must not uninstall anything)
		if [ ! -f "cache/$sync_name.zip" ]; then
			echo "  keep $n: no bundle cached, installed copy left as is"
			continue
		fi
		if up_to_date "$sync_name"; then
			sync_fresh="$sync_fresh $sync_name"
			continue
		fi
		sync_tmp="$sync_ext/.$sync_name.tmp"
		rm -rf "$sync_tmp" "$sync_ext/$sync_name"
		mkdir -p "$sync_tmp"
		if ! unzip -oq "cache/$sync_name.zip" -d "$sync_tmp"; then
			echo "  FAILED $sync_name: bundle will not unpack, skipped"
			rm -rf "$sync_tmp"
			continue
		fi
		sync_root="$(ls -A "$sync_tmp")"   # zips unpack to <name>/..., drop that level
		if [ -d "$sync_tmp/$sync_root" ]; then
			mv "$sync_tmp/$sync_root" "$sync_ext/$sync_name"
			rm -rf "$sync_tmp"
		else
			mv "$sync_tmp" "$sync_ext/$sync_name"
		fi
		# <cached stamp> <served stamp> |OS|  - one line, rewritten whole on every install
		printf '%s %s |%s|\n' "$(stamp_get "pkgs/.$sync_name.stamp")" "$(stamp_get "pkgs/.$sync_name.up")" "$FLAG_NAME" >"pkgs/.$sync_name.status"
		sync_inst="$sync_inst $sync_name"
	done

	if [ -n "$(echo $sync_inst)" ]; then
		echo "  installed:$sync_inst"
	fi
	if [ -n "$(echo $sync_fresh)" ]; then
		echo "  already current on $FLAG_NAME: $(echo $sync_fresh | wc -w) pkg(s)"
	fi

	echo "== $FLAG_NAME -> $sync_ext"
	prune_ext "$sync_ext" " $sync_kept "
	echo 'restart Vicinae to pick up changes'
}

cmd_remove() { # <name>... [--win|--linux|--macos]
	os_flag "$@"
	take_extra "$@"
	pick_lists
	remove_names=""
	skip_next=""
	for a in "$@"; do
		if [ -n "$skip_next" ]; then
			skip_next=""
			continue
		fi
		case "$a" in
		--*) ;;
		*) remove_names="$remove_names $(norm_id "$a")" ;;
		esac
		[ "$a" = "--from" ] && skip_next=yes
	done
	[ -n "$(echo $remove_names)" ] || die 'usage: pkg.sh remove <name>... [--win|--linux|--macos]'

	remove_dirs="$(ext_dir_for "$(os_now)")"
	if [ -n "$FLAG" ]; then
		remove_dirs="$remove_dirs $(ext_dir_for "$FLAG_NAME")"
	fi
	for n in $remove_names; do
		echo "remove: $n"
		for d in $remove_dirs; do
			[ -n "$d" ] && guard_id "$n" && rm -rf "$d/$n"
		done
		# delete the payload first: the dirs and cache/ are easier to rebuild than a list line
		guard_id "$n" && rm -f "cache/$n.zip" "pkgs/$n.json" "pkgs/.$n.page" "pkgs/.$n.size" "pkgs/.$n.stamp"
	done

	# drop the lines too, else the next sync puts them right back; --from lists stay untouched
	for src in $LISTS; do
		case " $EXTRA_LISTS " in
		*" $src "*) continue ;;
		esac
		awk -v list="$remove_names" '
		BEGIN { n = split(list, a, " ") }
		{
			line = $0; sub(/\r$/, "", line)
			if (line !~ /^[[:space:]]*#/) {
				last = line; sub(/^.*\//, "", last)
				for (i = 1; i <= n; i++) if (last == a[i]) next
			}
			print
		}' "$src" >"$src.new" && mv "$src.new" "$src"
	done
}

case "${1:-}" in
fetch)
	shift
	cmd_fetch "$@"
	;;
list)
	shift
	cmd_list "$@"
	;;
sync)
	shift
	cmd_sync "$@"
	;;
remove)
	shift
	cmd_remove "$@"
	;;
*) die "usage: pkg.sh fetch [--win|--linux|--macos] | list [--win|--linux|--macos] | sync [--win|--linux|--macos] | remove <name>... [--win|--linux|--macos] | any of them take [--from <file>...]" ;;
esac
