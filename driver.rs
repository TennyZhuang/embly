use std::{
    fs::File,
    hint::black_box,
    io::{BufWriter, Write},
    time::Instant,
};
type Kernel = unsafe extern "C" fn(u64) -> u64;
struct Job {
    name: &'static str,
    n: usize,
    f: [Kernel; 4],
}
macro_rules! job {
    ($name:literal,$n:literal,$($func:ident),+) => {{
        extern "C" { $(fn $func(seed:u64)->u64;)+ }
        Job{name:$name,n:$n,f:[$($func),+]}
    }}
}
extern "C" {
    fn blood_last_trap_code() -> i32;
}
const ARMS: [&str; 4] = ["asm", "rust", "bl", "tuned"];
fn next(state: &mut u64) -> u64 {
    *state = state.wrapping_add(0x9e3779b97f4a7c15);
    let mut x = *state;
    x = (x ^ (x >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
    x = (x ^ (x >> 27)).wrapping_mul(0x94d049bb133111eb);
    x ^ (x >> 31)
}
fn shuffle<T>(a: &mut [T], state: &mut u64) {
    for i in (1..a.len()).rev() {
        let j = next(state) as usize % (i + 1);
        a.swap(i, j);
    }
}
#[inline(never)]
fn batch(f: Kernel, seeds: &[u64], results: &mut [u64]) -> u128 {
    let f = black_box(f);
    let t = Instant::now();
    for (&seed, out) in seeds.iter().zip(results.iter_mut()) {
        *out = unsafe { f(seed) };
    }
    black_box(results);
    t.elapsed().as_nanos()
}
fn main() {
    let jobs = [
        job!("sieve", 256, asm_sieve, rust_sieve, bl_sieve, tuned_sieve),
        job!(
            "heapsort",
            40,
            asm_heapsort,
            rust_heapsort,
            bl_heapsort,
            tuned_heapsort
        ),
        job!(
            "queens",
            28,
            asm_queens,
            rust_queens,
            bl_queens,
            tuned_queens
        ),
        job!(
            "collatz",
            5,
            asm_collatz,
            rust_collatz,
            bl_collatz,
            tuned_collatz
        ),
        job!(
            "matrix",
            320,
            asm_matrix,
            rust_matrix,
            bl_matrix,
            tuned_matrix
        ),
        job!(
            "mandel",
            2,
            asm_mandel,
            rust_mandel,
            bl_mandel,
            tuned_mandel
        ),
    ];
    let mut ledger = BufWriter::new(File::create(std::env::args().nth(1).unwrap()).unwrap());
    let mut state = 0x5ca1ab1e2026ab00;
    let mut order = Vec::new();
    for a in 0..4 {
        for b in 0..4 {
            for c in 0..4 {
                if a != b && a != c && b != c {
                    order.push([a, b, c, 6 - a - b - c]);
                }
            }
        }
    }
    assert_eq!(order.len(), 24);
    let mut sequence = [0, 1, 2, 3, 4, 5];
    println!("task,round,position,arm,seed_state,n,ns,digest");
    writeln!(ledger, "task,round,seed,value").unwrap();
    // Two full warmup rounds. Shuffle each block of 24 permutations.
    for r in -2i32..48 {
        if r % 24 == 0 {
            shuffle(&mut order, &mut state);
        }
        shuffle(&mut sequence, &mut state);
        for id in sequence {
            let j = &jobs[id];
            let base = state;
            let seeds: Vec<_> = (0..j.n).map(|_| next(&mut state)).collect();
            // The same input and destination buffers serve all four arms.
            let mut reference = vec![0; j.n];
            let mut dst = vec![0; j.n];
            let arms = order[r.rem_euclid(24) as usize];
            let mut times = [0; 4];
            for (p, &a) in arms.iter().enumerate() {
                dst.fill(0);
                times[p] = batch(j.f[a], &seeds, &mut dst);
                if a == 2 {
                    assert_eq!(unsafe { blood_last_trap_code() }, 0);
                }
                assert!(dst.iter().all(|&x| x > 0));
                if p == 0 {
                    reference.copy_from_slice(&dst);
                } else {
                    assert_eq!(reference, dst, "{} {} {}", j.name, r, ARMS[a]);
                }
            }
            if r < 0 {
                continue;
            }
            let mut digest = 0u64;
            for (s, x) in seeds.iter().zip(&reference) {
                digest = digest.rotate_left(7) ^ x;
                writeln!(ledger, "{},{r},{s},{x}", j.name).unwrap();
            }
            for (p, &a) in arms.iter().enumerate() {
                println!(
                    "{},{r},{p},{},{base},{},{},{digest}",
                    j.name, ARMS[a], j.n, times[p]
                );
            }
        }
    }
    ledger.flush().unwrap();
}
