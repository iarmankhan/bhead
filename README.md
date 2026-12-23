# bhead

[![Compatibility](https://github.com/iarmankhan/bhead/actions/workflows/check.yml/badge.svg)](https://github.com/iarmankhan/bhead/actions/workflows/check.yml)

A standalone implementation of GNU `head` in [Blood](https://blood-lang.org/). Preview source files, limit search results or cap a log excerpt by byte count. The executable runs alongside your system tools.

```sh
bhead -n 40 main.blood
git diff | bhead -c 4KiB
git ls-files -z | bhead -z -n 10
bhead -n -2 build.log
```

With no flags, print ten lines. Use `-` for standard input. A negative count omits the last N records or bytes. Combine `-q` or `-v` with multiple paths to suppress or force headers. Run `bhead --help` for the option list.

## Benchmarks

On Linux x86-64, **bhead 0.1.0 took 30% less time to preview 40 lines** than GNU head 9.12. Reading the entire 19,907-line coreutils manual took 53% less time.

![Median wall time in microseconds for bhead and GNU head 9.12, with exact values in the table below](benchmarks/bhead-vs-gnu-head.png)

| Workload | bhead 0.1.0 | GNU head 9.12 | GNU head 9.4 | Less time vs 9.12 |
| --- | ---: | ---: | ---: | ---: |
| Empty input | 372.4 µs | 490.4 µs | 496.2 µs | 24% |
| First 40 lines | 335.2 µs | 475.8 µs | 476.3 µs | 30% |
| First 4 KiB | 351.2 µs | 489.3 µs | 487.3 µs | 28% |
| Entire manual | 468.4 µs | 997.9 µs | 991.8 µs | 53% |

Lower is better. Each figure is the median of five run medians on an Intel Core i9-9900K with warm files. Timings include process startup. The published Linux binary links libc statically, while the GNU binaries load it at startup. Results vary by machine, build and workload.

[Reproduce the benchmarks](benchmarks/README.md) · [See all five runs](benchmarks/linux-x86_64.txt) · [Inspect the harness](scripts/benchmark.py)

## Install

On Apple silicon (macOS 15 or newer) or Linux (x86-64 or ARM64), use the [Homebrew tap](https://github.com/iarmankhan/homebrew-tap).

```sh
brew install iarmankhan/tap/bhead
bhead --version
```

[Download native binaries and SHA-256 checksums](https://github.com/iarmankhan/bhead/releases/latest) for a manual installation. The macOS executable has an ad-hoc signature and is not notarized. There is no Intel Mac build.

## Build from source

Tested on Linux x86-64 with [Blood 0.0.19](https://github.com/anomalyco/blood/releases/tag/v0.0.19) and Clang 18. Blood is pre-alpha, so use the pinned version.

```sh
git clone https://github.com/iarmankhan/bhead.git
cd bhead
scripts/build-release.sh
./bhead -n 5 README.md
mkdir -p "$HOME/.local/bin"
install -m755 bhead "$HOME/.local/bin/bhead"
```

On Linux, the release script builds a static position-independent executable. This reduces startup work at the cost of a larger binary. Install glibc development files and binutils first. Rebuild when libc receives fixes. For a smaller dynamically linked binary, run `blood build --release -o bhead` instead.

## Verify against GNU

Run the following as an unprivileged user on Linux with Bash, a C build toolchain, Make, Perl, curl and xz.

```sh
blood check
blood test
blood lint
scripts/build-release.sh
scripts/regressions.sh
scripts/run-upstream.sh ./bhead 9.12
scripts/run-upstream.sh ./bhead 9.4
```

The [runner](scripts/run-upstream.sh) downloads and verifies a pinned GNU release, builds it in a temporary directory, and runs every shell and Perl suite in [tests/head](https://github.com/coreutils/coreutils/tree/v9.12/tests/head) with expensive tests enabled. It replaces only the temporary build's `src/head` with the supplied binary, reruns the same tests and verifies the binary stayed in place. A skipped suite or missing exhaustive case fails the run. The system `head` stays untouched.

| GNU release | Dedicated suites passed | Perl cases within those suites |
| --- | ---: | ---: |
| 9.12 | 7/7 | 1,925 |
| 9.4 | 5/5 | 1,925 |

The releases share many tests. Local regression checks also cover invalid UTF-8 filenames, an open input pipe, shared stdin positions and a memory limit smaller than the omitted file suffix.

## Scope

- Independent MIT-licensed implementation targeting GNU 9.12 behavior in the C locale. Earlier versions differ on header quoting and count overflow.
- Regular files support shared input offsets. Large regular files use positional reads to locate an omitted suffix. On pipes, negative counts can require memory proportional to the omitted suffix.
- Help, version text and some diagnostics differ. There is no localization. The full upstream suites run on Linux x86-64. Linux ARM64 and Apple silicon have native smoke tests.
- Please include the command, minimal input, platform, GNU version and expected output in compatibility reports.
