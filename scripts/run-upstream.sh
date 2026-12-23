#!/usr/bin/env bash
# Run as an unprivileged user on Linux with GNU build tools, Perl, curl and xz.
set -euo pipefail

candidate=$(realpath "${1:-./bhead}")
if [[ ! -f $candidate || ! -x $candidate ]]; then
    echo "Expected an executable at $candidate" >&2
    exit 2
fi

work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cd "$work"
version=${2:-9.12}
case "$version" in
    9.4)  sha256=ea613a4cf44612326e917201bbbcdfbd301de21ffc3b59b6e5c07e040b275e52 ;;
    9.12) sha256=a480198559733e9b3da999e90543ac6f888a2caa544d8d664c5a1f17e528e210 ;;
    *) echo "Choose GNU coreutils 9.4 or 9.12" >&2; exit 2 ;;
esac
archive=coreutils-$version.tar.xz
curl -fsSL --retry 3 "https://ftp.gnu.org/gnu/coreutils/$archive" -o "$archive"
echo "$sha256  $archive" | sha256sum -c -
tar -xf "$archive"
cd "coreutils-$version"
./configure --disable-nls --disable-dependency-tracking >configure.log || { tail -50 configure.log; exit 1; }
make -j"${JOBS:-4}" >build.log || { tail -50 build.log; exit 1; }

tests=(tests/head/*.sh tests/head/*.pl)
run_suite() {
    echo "Running ${#tests[@]} GNU head suites against $1"
    # check-TESTS uses Automake's test driver without rebuilding src/head.
    make check-TESTS VERBOSE=yes RUN_EXPENSIVE_TESTS=yes TESTS="${tests[*]}" || {
        cat tests/test-suite.log
        exit 1
    }
    # Automake normally allows skips. Require every suite to actually pass.
    for test in "${tests[@]}"; do
        grep -qx ':test-result: PASS' "${test%.*}.trs" || {
            cat "${test%.*}.log"
            exit 1
        }
    done
    # The final exhaustive pipe case is generated only in expensive mode.
    grep -q '^elidel21-21p\.\.\.' tests/head/head-elide-tail.log || {
        echo "Missing expensive GNU test cases" >&2
        exit 1
    }
    grep -c '\.\.\.$' tests/head/head{,-elide-tail}.log
}

run_suite "GNU coreutils $version"
install -m 755 "$candidate" src/head
run_suite "$candidate"
cmp "$candidate" src/head
