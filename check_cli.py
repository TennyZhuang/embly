"""Audit each one-kernel executable and report size, identity and agreement."""
import hashlib
import json
import os
from pathlib import Path
import random
import re
import struct
import subprocess
import sys
import time

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT))
from reference import SEEDS, reference

if not __debug__:
    raise RuntimeError("Run without -O so validation checks are enabled")

TASKS = ("sieve", "heapsort", "queens", "collatz", "matrix", "mandel")
ARMS = ("asm", "rust", "bl", "tuned")
BAD = (0, 1, 7, 9, 31, 8192)
U64 = struct.Struct("<Q")


def details(path):
    full = path.with_suffix(".full")
    standard = path.with_suffix(".strip")
    env = dict(os.environ, LC_ALL="C")
    text = subprocess.check_output(["readelf", "-d", full], text=True, env=env)
    sections = subprocess.check_output(["size", "-A", full], text=True, env=env)
    matches = re.findall(r"^\.text\s+(\d+)", sections, re.M)
    assert len(matches) == 1, (full, "expected exactly one .text section")
    return {
        "file_bytes": path.stat().st_size,
        "text_bytes": int(matches[0]),
        "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
        "needed": re.findall(r"\(NEEDED\).*?\[(.*?)\]", text),
        "standard": standard.stat().st_size,
    }


def check(path, seeds, expected):
    for seed in seeds:
        r = subprocess.run([path], input=U64.pack(seed), capture_output=True,
                           timeout=5, check=True)
        assert not r.stderr and len(r.stdout) == U64.size, (path, seed)
        value, = U64.unpack(r.stdout)
        assert value > 0, (path, seed, "unexpected zero result")
        assert value == expected.setdefault(seed, value), (path, seed, value, expected[seed])
    for n in BAD:
        r = subprocess.run([path], input=bytes(n), capture_output=True, timeout=5)
        assert r.returncode == 2 and not r.stdout and not r.stderr, (path, n)
    # Use nonzero bytes in both chunks to catch accidental zero filling.
    seed = SEEDS[-1]
    packet = U64.pack(seed)
    with subprocess.Popen([path], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                          stderr=subprocess.PIPE) as p:
        try:
            p.stdin.write(packet[:3])
            p.stdin.flush()
            time.sleep(0.01)
            out, err = p.communicate(packet[3:], timeout=5)
        except subprocess.TimeoutExpired:
            p.kill()
            p.communicate()
            raise
        assert p.returncode == 0 and not err and out == U64.pack(expected[seed]), (path, "split")


def main():
    rng = random.Random(0x7015)
    seeds = list(SEEDS) + [1, 9, 10, 999, 1000, 32767, 32768, 65535]
    seeds += [rng.getrandbits(64) for _ in range(24)]
    assert len(seeds) == len(set(seeds)) == 36
    oracle = {seed: reference(seed) for seed in SEEDS}
    assert all(len(values) == len(TASKS) for values in oracle.values())
    report = {arm: {} for arm in ARMS}
    for i, task in enumerate(TASKS):
        expected = {seed: values[i] for seed, values in oracle.items()}
        for arm in ARMS:
            path = ROOT / "tmp" / arm / task
            check(path, seeds, expected)
            report[arm][task] = details(path)
    print(json.dumps(dict(binaries=report, oracle=oracle, agreement=len(seeds),
                          bad_lengths=BAD, split_read=True), indent=2))


if __name__ == "__main__":
    main()
