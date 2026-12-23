"""Measure complete process runs with warm files. Run from the repository root."""
import argparse
import os
import statistics
import subprocess
import time
from pathlib import Path


def measure(commands, args, rounds):
    outputs = [subprocess.check_output([exe, *args]) for exe in commands]
    if any(data != outputs[0] for data in outputs[1:]):
        raise SystemExit(f"output mismatch for {args}")
    samples = [[] for _ in commands]
    with open(os.devnull, "wb") as sink:
        for i in range(rounds + 10):
            # Rotate first position to distribute scheduling and cache effects.
            for j in range(len(commands)):
                k = (i + j) % len(commands)
                start = time.perf_counter_ns()
                subprocess.run([commands[k], *args], stdout=sink, check=True)
                elapsed = time.perf_counter_ns() - start
                if i >= 10:
                    samples[k].append(elapsed / 1000)
    return [statistics.median(times) for times in samples]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="source file with at least 40 lines")
    parser.add_argument("manual", type=Path, help="GNU doc/coreutils.texi")
    parser.add_argument("--bytes-file", type=Path, default=Path("args.blood"))
    parser.add_argument("--commands", nargs="+", default=["/usr/bin/head", "./bhead"])
    opts = parser.parse_args()
    os.environ["LC_ALL"] = "C"
    print("Median microseconds:", *opts.commands, flush=True)
    for label, args, rounds in [
        ("empty", ["-n1", "/dev/null"], 500),
        ("lines", ["-n40", opts.source], 500),
        ("bytes", ["-c4KiB", opts.bytes_file], 500),
        ("manual", ["-n100000", opts.manual], 100),
    ]:
        times = measure(opts.commands, args, rounds)
        print(label, *(round(t, 1) for t in times), flush=True)


if __name__ == "__main__":
    main()
