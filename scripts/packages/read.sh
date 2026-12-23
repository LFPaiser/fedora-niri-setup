#!/usr/bin/env bash
# The one reader of the package-list format, sourced by scripts/system.sh and
# ci/packages.sh so the two cannot read a file differently.
#
#   pkg_read <path>
#
# Prints each entry of a scripts/packages/*.txt file as "<line>\t<entry>", in
# file order. '#' starts a comment, to the end of the line; blank lines and
# surrounding whitespace are ignored. RPM macros (f%{fedora}-backgrounds-base)
# are expanded with one `rpm -E` over the file. A *-swaps.txt entry is two
# words, "from to", written with one space between them; every other entry is
# one word. Fails, naming the file and line on stderr, when the file is
# missing, rpm -E fails, or a line holds the wrong number of words.
pkg_read() {
    local path=$1 text want=1 n=0 line words
    [ -f "$path" ] || { echo "missing package list: $path" >&2; return 1; }
    case "${path##*/}" in *-swaps.txt) want=2 ;; esac
    text=$(sed -e 's/#.*//' "$path") || { echo "reading $path failed" >&2; return 1; }
    # Blank lines stay in the text, so a line number is still the file's.
    if [[ $text == *%* ]]; then
        local before
        before=$(wc -l <<<"$text")
        text=$(rpm -E "$text") || { echo "$path: rpm -E failed" >&2; return 1; }
        [ "$(wc -l <<<"$text")" = "$before" ] ||
            { echo "$path: a macro expanded to more than one line" >&2; return 1; }
    fi
    while IFS= read -r line; do
        n=$((n + 1))
        read -r -a words <<<"$line"
        [ ${#words[@]} -eq 0 ] && continue
        if [ ${#words[@]} -ne "$want" ]; then
            if [ "$want" -eq 2 ]; then echo "$path:$n: expected 'from to'" >&2
            else echo "$path:$n: expected one name per line" >&2; fi
            return 1
        fi
        printf '%s\t%s\n' "$n" "${words[*]}"
    done <<<"$text"
}
