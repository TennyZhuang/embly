use std::hint::black_box;
use std::time::Instant;
const WS: usize = 32768;
#[repr(align(64))]
struct Aligned([u8; WS]);
type F = unsafe extern "C" fn(*const u8) -> usize;
macro_rules! row {
    ($label:literal,$($f:ident),+) => {{
        extern "C" {$(fn $f(x:*const u8)->usize;)+}
        ($label,[$($f as F),+])
    }}
}
fn rng(s: &mut u32) -> u32 {
    *s = s.wrapping_mul(1664525).wrapping_add(1013904223);
    *s >> 8
}
fn answer(kind: &str, x: &[u8]) -> usize {
    match kind {
        "lines" => x.iter().filter(|&&b| b == 10).count(),
        "sum" => x.iter().map(|&b| b as usize).sum(),
        "digits" => x.iter().all(u8::is_ascii_digit) as usize,
        "hex" => x.iter().all(u8::is_ascii_hexdigit) as usize,
        "space" => x.iter().filter(|&&b| matches!(b, 9..=13 | 32)).count(),
        "nul" => x.iter().position(|&b| b == 0).unwrap_or(x.len()),
        "ascii" => x.is_ascii() as usize,
        "empty" | "load" => 1,
        _ => unreachable!(),
    }
}
#[inline(never)]
fn timed(f: F, a: &Aligned, sz: usize, repeat: usize, expect: usize) -> u128 {
    let t = Instant::now();
    let mut total = 0;
    for _ in 0..repeat {
        for block in black_box(&a.0).chunks_exact(sz) {
            total += unsafe { f(block.as_ptr()) };
        }
    }
    let ns = t.elapsed().as_nanos();
    assert_eq!(black_box(total), expect * repeat);
    ns
}
fn main() {
    let groups = [
        row!("load", b512_load, b1024_load, b2048_load, b4096_load),
        row!("empty", b512_empty, b1024_empty, b2048_empty, b4096_empty),
        row!("sum", b512_sum, b1024_sum, b2048_sum, b4096_sum),
        row!("lines", b512_lines, b1024_lines, b2048_lines, b4096_lines),
        row!(
            "digits",
            b512_digits,
            b1024_digits,
            b2048_digits,
            b4096_digits
        ),
        row!("hex", b512_hex, b1024_hex, b2048_hex, b4096_hex),
        row!("space", b512_space, b1024_space, b2048_space, b4096_space),
        row!("ascii", b512_ascii, b1024_ascii, b2048_ascii, b4096_ascii),
        row!("nul", b512_nul, b1024_nul, b2048_nul, b4096_nul),
    ];
    let mut state = 8391u32;
    let mut a = Aligned([0; WS]);
    let mut order: Vec<usize> = (0..36).collect();
    println!("round,order,task,length,calls,ns,checksum");
    for r in 0..35 {
        for i in (1..36).rev() {
            let j = rng(&mut state) as usize % (i + 1);
            order.swap(i, j);
        }
        for (pos, &n) in order.iter().enumerate() {
            let (kind, fs) = groups[n / 4];
            let f = fs[n % 4];
            let sz = 512 << (n % 4);
            let mut s = 913;
            for x in &mut a.0 {
                let b = (rng(&mut s) >> 16) as u8;
                *x = match kind {
                    "hex" => b"0123456789ABCDEFabcdef"[b as usize % 22],
                    "digits" => b'0' + b % 10,
                    "lines" => {
                        if b < 4 {
                            10
                        } else {
                            b'a' + b % 26
                        }
                    }
                    "space" => {
                        if b < 48 {
                            [9, 10, 11, 12, 13, 32][b as usize % 6]
                        } else {
                            b'a' + b % 26
                        }
                    }
                    "ascii" => b % 128,
                    "nul" => 1 + b % 255,
                    _ => b,
                }
            }
            let mut expect = 0;
            for block in a.0.chunks_exact_mut(sz) {
                let before = answer(kind, block);
                assert_eq!(before, unsafe { f(block.as_ptr()) });
                if !matches!(kind, "empty" | "load") {
                    let last = block[sz - 1];
                    block[sz - 1] = match kind {
                        "lines" | "space" => {
                            if matches!(last, 9..=13 | 32) {
                                65
                            } else {
                                10
                            }
                        }
                        "nul" => 0,
                        "sum" => last ^ 1,
                        _ => 255,
                    };
                    let after = answer(kind, block);
                    assert_ne!(before, after);
                    assert_eq!(after, unsafe { f(block.as_ptr()) });
                    block[sz - 1] = last;
                }
                expect += before;
            }
            timed(f, &a, sz, 256, expect);
            let repeats = 4096;
            let ns = timed(f, &a, sz, repeats, expect);
            if r >= 3 {
                println!(
                    "{},{pos},{kind},{sz},{},{ns},{}",
                    r - 3,
                    repeats * WS / sz,
                    repeats * expect
                );
            }
        }
    }
}
