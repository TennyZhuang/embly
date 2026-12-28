#!/usr/bin/env python3
"""Independent, untimed result checks for the six seeded benchmarks.

Each output line contains seed, sieve, heapsort, queens, collatz, matrix,
and mandel, in that order. Use a Python 3 interpreter with binary64 floats.
"""

U64_MAX = (1 << 64) - 1
SEEDS = (0, U64_MAX, 0xD1B54A32D192ED06, 0x8CB92BA72F3D8DDB)


def sieve(seed):
    """Count all primes up to and including the bound."""
    n = 32768 + seed % 32768
    prime = bytearray([1]) * (n + 1)
    prime[0] = prime[1] = 0
    p = 2
    while p * p <= n:
        if prime[p]:
            for multiple in range(p * p, n + 1, p):
                prime[multiple] = 0
        p += 1
    return sum(prime)


def heapsort(seed):
    """Check the order-sensitive sum using Python's built-in sort."""
    state = seed
    values = []
    for _ in range(2048):
        state = (6364136223846793005 * state + 1442695040888963407) & U64_MAX
        values.append(state >> 32)
    return sum(i * value for i, value in enumerate(sorted(values), 1))


def queens(seed):
    """Ten queens, excluding one square in the first row."""
    blocked = seed % 10

    def place(row, columns, diagonals, antidiagonals):
        if row == 10:
            return 1
        count = 0
        for col in range(10):
            if row == 0 and col == blocked:
                continue
            if (col in columns or row - col in diagonals
                    or row + col in antidiagonals):
                continue
            count += place(row + 1, columns | {col},
                           diagonals | {row - col}, antidiagonals | {row + col})
        return count

    return place(0, set(), set(), set())


def collatz(seed):
    """Count individual odd and even steps until each start reaches one."""
    first = seed % 1000 + 1
    total = 0
    for n in range(first, first + 10000):
        while n > 1:
            n = 3 * n + 1 if n % 2 else n // 2
            total += 1
    return total


def matrix(seed):
    """Generate two row-major matrices, then form row/column dot products."""
    state = seed & 0xFFFFFFFF

    def next_row():
        nonlocal state
        row = []
        for _ in range(64):
            state = (1664525 * state + 1013904223) & 0xFFFFFFFF
            row.append(state >> 24)
        return row

    a = [next_row() for _ in range(64)]
    b = [next_row() for _ in range(64)]
    columns = list(zip(*b))
    total = 0
    for i, row in enumerate(a):
        for j, column in enumerate(columns):
            dot = sum(x * y for x, y in zip(row, column))
            total += (64 * i + j + 1) * dot
    return total


def mandel(seed):
    """Sample exact dyadic coordinates, checking escape after each update."""
    x_start = -4352 + 2 * (seed & 255)
    y_start = -2432 + ((seed >> 8) & 255)
    total = 0
    for col in range(256):
        cx = (x_start + 24 * col) / 2048.0
        for row in range(192):
            cy = (y_start + 24 * row) / 2048.0
            x = y = 0.0
            for _ in range(100):
                product = x * y
                x = (x * x - y * y) + cx
                y = (product + product) + cy
                total += 1
                if x * x + y * y > 4.0:
                    break
    return total


def reference(seed):
    """Return all six unsigned results for one unsigned 64-bit seed."""
    if type(seed) is not int or not 0 <= seed <= U64_MAX:
        raise ValueError("seed must be an unsigned 64-bit integer")
    return (sieve(seed), heapsort(seed), queens(seed), collatz(seed),
            matrix(seed), mandel(seed))


if __name__ == "__main__":
    for seed in SEEDS:
        print(seed, *reference(seed))
