#!/usr/bin/env bash
# Cases beyond the dedicated GNU suites. Run from the repository root.
set -euo pipefail
export LC_ALL=C
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT

# A UTF-8 conversion would silently read the second file instead.
printf 'raw\n' > "$work/"$'\xff'
printf 'wrong\n' > "$work/"$'\xef\xbf\xbd'
./bhead "$work/"$'\xff' > "$work/out"
cmp "$work/"$'\xff' "$work/out"

# A seekable suffix larger than available memory must not be stored in RAM.
truncate -s 48M "$work/large"
for unit in -n -c; do
    (ulimit -v 32768 && ./bhead "$unit" -100G "$work/large") > "$work/out"
    test ! -s "$work/out"
done

# Stop without waiting for a producer to close its end of a pipe.
mkfifo "$work/input"
timeout 5 bash -c 'exec 3<> "$1"; printf "one\ntwo\n" >&3; ./bhead -n1 <&3' _ "$work/input" > "$work/out"
printf 'one\n' | cmp - "$work/out"

# Compare shared descriptor positions when no complete prefix remains.
truncate -s 12000 "$work/record"
for tool in /usr/bin/head ./bhead; do
    ("$tool" -n -1 && cat) < "$work/record" > "$work/${tool##*/}.remaining"
done
cmp "$work/head.remaining" "$work/bhead.remaining"

# A block beyond the first can contain the final separator followed by
# another record. Preserve it for a second reader on the same input.
seq 1 4000 > "$work/lines"
for tool in /usr/bin/head ./bhead; do
    ("$tool" -n 3000 && "$tool" -n 1) < "$work/lines" > "$work/${tool##*/}.prefix"
done
cmp "$work/head.prefix" "$work/bhead.prefix"
