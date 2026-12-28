use std::hint::black_box;
use std::time::Instant;

const N: usize = 4096;
const P: usize = 8;
type Page = [u8; N];
#[repr(align(64))]
struct Batch([Page; P]);
type Single = unsafe extern "C" fn(*const u8) -> usize;
type Multiple = unsafe extern "C" fn(*const u8, usize) -> usize;
#[derive(Clone, Copy)]
enum Run {
    One(Single),
    Many(Multiple),
}
impl Run {
    #[inline(always)]
    fn eval(self, pages: &[Page]) -> usize {
        // These are always whole pages. All routines treat the input as read-only.
        unsafe {
            match self {
                Run::One(f) => pages.iter().map(|p| f(p.as_ptr())).sum(),
                Run::Many(f) => f(pages.as_ptr().cast(), pages.len() * N),
            }
        }
    }
}
extern "C" {
    fn blood_last_trap_code() -> i32;
}
struct Test {
    name: &'static str,
    runs: [Run; 4],
}
macro_rules! task {
    ($nm:literal,$a:ident,$r:ident,$b:ident,$s:ident) => {{
        extern "C" {
            fn $a(p: *const u8) -> usize;
            fn $r(p: *const u8) -> usize;
            fn $b(p: *const u8, len: usize) -> usize;
            fn $s(p: *const u8) -> usize;
        }
        Test {
            name: $nm,
            runs: [Run::One($a), Run::One($r), Run::Many($b), Run::One($s)],
        }
    }};
}
const TASKS: [Test; 7] = [
    task!("hex", asm_hex, rust_hex, bl_hex, simd_hex),
    task!("digits", asm_digits, rust_digits, bl_digits, simd_digits),
    task!("lines", asm_lines, rust_lines, bl_lines, simd_lines),
    task!("space", asm_space, rust_space, bl_space, simd_space),
    task!("sum", asm_sum, rust_sum, bl_sum, simd_sum),
    task!("ascii", asm_ascii, rust_ascii, bl_ascii, simd_ascii),
    task!("nul", asm_nul, rust_nul, bl_nul, simd_nul),
];
fn reference(name: &str, x: &Page) -> usize {
    match name {
        "hex" => (x.iter().all(|&b| b"abcdefABCDEF0123456789".contains(&b))) as usize,
        "digits" => x.iter().all(|&b| (48..=57).contains(&b)) as usize,
        "lines" => x.iter().filter(|&&b| b == 10).count(),
        "space" => x
            .iter()
            .filter(|&b| [32, 9, 10, 11, 12, 13].contains(b))
            .count(),
        "sum" => x.iter().map(|b| *b as usize).sum(),
        "ascii" => (x.iter().copied().max().unwrap() < 128) as usize,
        "nul" => x.iter().position(|&b| b == 0).unwrap_or(N),
        _ => unreachable!(),
    }
}
fn check(t: &Test, x: &[Page]) -> usize {
    let want = x.iter().map(|p| reference(t.name, p)).sum();
    for (j, &f) in t.runs.iter().enumerate() {
        let v = f.eval(x);
        if j == 2 {
            assert_eq!(unsafe { blood_last_trap_code() }, 0);
        }
        assert_eq!(v, want, "{} arm {j}", t.name);
    }
    want
}
fn byte(state: &mut u32) -> u8 {
    *state = state.wrapping_mul(1664525).wrapping_add(1013904223);
    (*state >> 24) as u8
}
fn validate() {
    let mut state = 1;
    let mut a = [b'0'; N + 64];
    for n in 0..512 {
        if n < 256 {
            a.fill(n as u8);
        } else {
            for b in &mut a {
                *b = byte(&mut state);
            }
        }
        let offset = n % 64;
        let x: &Page = a[offset..offset + N].try_into().unwrap();
        for t in &TASKS {
            check(t, std::slice::from_ref(x));
        }
    }
    for i in 0..N {
        let mut p = [b'2'; N];
        p[i] = 0;
        check(&TASKS[6], &[p]);
        p[i] = 255;
        check(&TASKS[5], &[p]);
        check(&TASKS[0], &[p]);
        check(&TASKS[1], &[p]);
        p[i] = 10;
        check(&TASKS[2], &[p]);
        check(&TASKS[3], &[p]);
        check(&TASKS[4], &[p]);
    }
    for b in 0..=255 {
        let mut p = [b'7'; N];
        p[3911] = b;
        for t in &TASKS {
            check(t, &[p]);
        }
    }
}
fn make(t: &Test, seed: u32, early: bool) -> Batch {
    let mut x = Batch([[0; N]; P]);
    let mut state = seed;
    for p in &mut x.0 {
        for b in &mut *p {
            let c = byte(&mut state);
            *b = match t.name {
                "hex" => b"0123456789ABCDEFabcdef"[c as usize % 22],
                "digits" => 48 + c % 10,
                "lines" => {
                    if c < 4 {
                        10
                    } else {
                        b'a' + c % 26
                    }
                }
                "space" => {
                    if c < 48 {
                        [9, 10, 11, 12, 13, 32][c as usize % 6]
                    } else {
                        b'a' + c % 26
                    }
                }
                "sum" => c,
                "ascii" => c % 128,
                "nul" => 1 + c % 255,
                _ => unreachable!(),
            };
        }
        if early {
            p[0] = if t.name == "nul" { 0 } else { 255 };
        }
    }
    x
}
#[inline(never)]
fn timed(f: Run, x: &Batch, loops: usize, want: usize) -> u128 {
    let mut v = 0;
    let start = Instant::now();
    for _ in 0..loops {
        v += f.eval(black_box(&x.0));
    }
    let ns = start.elapsed().as_nanos();
    assert_eq!(black_box(v), loops * want);
    assert_eq!(unsafe { blood_last_trap_code() }, 0);
    ns
}
fn main() {
    let args: Vec<_> = std::env::args().collect();
    let rounds: usize = args[1].parse().unwrap();
    let loops: usize = args[2].parse().unwrap();
    let seed: u32 = args[3].parse().unwrap();
    assert!(rounds > 0 && rounds % 4 == 0 && loops > 0);
    validate();
    eprintln!("validation passed: uniform, random, 64 offsets, every byte at one position, boundary cases at all positions");
    println!("task,input,seed,round,position,arm,pages,expected,ns");
    for early in [false, true] {
        for t in &TASKS {
            if early && !matches!(t.name, "hex" | "digits" | "nul" | "ascii") {
                continue;
            }
            let x = make(t, seed, early);
            for p in &x.0 {
                check(t, std::slice::from_ref(p));
            }
            let want = check(t, &x.0);
            for &f in &t.runs {
                timed(f, &x, loops, want);
            }
            for i in 0..rounds {
                // Williams design. Balance position and the preceding arm.
                for (pos, off) in [0, 1, 3, 2].into_iter().enumerate() {
                    let k = (i + off + seed as usize) % 4;
                    let arm = ["asm", "rust", "blood", "intrinsics"][k];
                    let ns = timed(t.runs[k], &x, loops, want);
                    println!(
                        "{},{},{seed},{i},{pos},{arm},{},{},{ns}",
                        t.name,
                        if early { "first" } else { "full" },
                        loops * P,
                        want * loops
                    );
                }
            }
        }
    }
}
