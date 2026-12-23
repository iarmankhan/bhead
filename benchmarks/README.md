# Reproduce the bhead 0.1.0 benchmarks

The [five recorded runs](linux-x86_64.txt) compare the published Linux x86-64 binary against Ubuntu's GNU head 9.4 and a local build of GNU head 9.12. The columns `gnu94`, `gnu12` and `blood` identify those three executables. Each number is one run's median wall time in microseconds.

The host ran Ubuntu 24.04.5, Linux 6.8 and Python 3.12.3 on an Intel Core i9-9900K. The Blood binary was statically linked and both GNU binaries used dynamic linking. The results include that difference in startup costs.

## Inputs

| Label | Arguments | Input | Timed launches per program per run |
| --- | --- | --- | ---: |
| empty | `-n1` | `/dev/null` | 500 |
| lines | `-n40` | [main.blood](../main.blood), 71 lines | 500 |
| bytes | `-c4KiB` | [args.blood](../args.blood), 7,372 bytes | 500 |
| manual | `-n100000` | GNU coreutils 9.12 `doc/coreutils.texi`, 19,907 lines and 683,185 bytes | 100 |

The manual case reads through EOF. The [Python harness](../scripts/benchmark.py) checks stdout for equality, then warms each program ten times per workload. It rotates launch order, sets `LC_ALL=C`, and times each subprocess from launch through exit with stdout redirected to `/dev/null`. The timer includes Python's process-launch overhead. Files are warm and the host is shared. These measurements do not cover cold storage, pipes, or terminal rendering.

For each column and workload, take the median of the five run medians. Compute the time reduction as `100 × (1 − bhead / GNU 9.12)` and round to the nearest whole percent. For example, the manual took 468.4 µs for bhead and 997.9 µs for GNU 9.12.

## Run locally

From the repository root on Linux x86-64, use Bash with Python 3, Git, curl, xz, Make and a C build toolchain. The first baseline uses your installed `/usr/bin/head`. Check its version before comparing results. The following commands build only the GNU 9.12 baseline and use the prebuilt bhead release.

```bash
set -e
work=$(mktemp -d)
git archive v0.1.0 main.blood args.blood scripts/benchmark.py | tar -x -C "$work"
cd "$work"
cp /usr/bin/head gnu94
./gnu94 --version

curl -fsSLO https://github.com/iarmankhan/bhead/releases/download/v0.1.0/bhead-0.1.0-linux-x86_64.tar.gz
echo '4b20a2ac904a397c35eb001fa9f99eab32f067be0d874691b8de751f91ad9276  bhead-0.1.0-linux-x86_64.tar.gz' | sha256sum -c -
tar -xzf bhead-0.1.0-linux-x86_64.tar.gz
cp bhead-0.1.0-linux-x86_64/bhead blood

curl -fsSLO https://ftp.gnu.org/gnu/coreutils/coreutils-9.12.tar.xz
echo 'a480198559733e9b3da999e90543ac6f888a2caa544d8d664c5a1f17e528e210  coreutils-9.12.tar.xz' | sha256sum -c -
tar -xf coreutils-9.12.tar.xz
(cd coreutils-9.12 && ./configure --disable-nls --disable-dependency-tracking && make -j4)
cp coreutils-9.12/src/head gnu12

for run in 1 2 3 4 5; do
  python3 scripts/benchmark.py main.blood coreutils-9.12/doc/coreutils.texi \
    --commands ./gnu94 ./gnu12 ./blood
done
```
