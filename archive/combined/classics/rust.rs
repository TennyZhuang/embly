#![no_std]
const MASK: u64 = 1023;
fn place(cols: u64, left: u64, right: u64, mut free: u64, rows: u32) -> u64 {
    if rows == 1 {
        return (free != 0) as u64;
    }
    let mut total = 0;
    while free != 0 {
        let b = free & free.wrapping_neg();
        free &= free - 1;
        let c = cols | b;
        let l = (left | b) << 1;
        let r = (right | b) >> 1;
        total += place(c, l, r, MASK & !(c | l | r), rows - 1);
    }
    total
}

#[no_mangle]
pub extern "C" fn rust_queens(seed: u64) -> u64 {
    place(0, 0, 0, MASK ^ (1 << (seed % 10)), 10)
}

#[no_mangle]
pub extern "C" fn rust_collatz(seed: u64) -> u64 {
    let first = (seed % 1000) as u32 + 1;
    let mut steps = 0u64;
    for start in first..first + 10000 {
        let mut x = start;
        while x > 1 {
            x = if x & 1 != 0 { 3 * x + 1 } else { x >> 1 };
            steps += 1;
        }
    }
    steps
}
