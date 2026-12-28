use std::hint::black_box;
use std::time::Instant;

const N: usize = 4096;
const PAGES: usize = 16384; // scan 64 MiB per sample
const SIZES: [usize; 6] = [1, 2, 8, 64, 1024, 16384];
const ROUNDS: usize = 18;
#[repr(align(64))]
#[derive(Clone, Copy)]
struct Page([u8; N]);
type F = unsafe extern "C" fn(*const u8) -> usize;
unsafe extern "C" {
    fn asm_hex(p: *const u8) -> usize;
    fn asm_digits(p: *const u8) -> usize;
    fn asm_lines(p: *const u8) -> usize;
    fn asm_space(p: *const u8) -> usize;
    fn asm_sum(p: *const u8) -> usize;
    fn asm_ascii(p: *const u8) -> usize;
    fn asm_nul(p: *const u8) -> usize;
}
const TASKS: [(&str, F); 7] = [
    ("hex", asm_hex), ("digits", asm_digits), ("lines", asm_lines),
    ("space", asm_space), ("sum", asm_sum), ("ascii", asm_ascii), ("nul", asm_nul),
];

fn prepare(name: &str, data: &mut [Page], f: F) -> Vec<usize> {
    let mut state = 0xdecadeu32;
    let mut prefix = vec![0usize];
    for Page(p) in data {
        for b in p.iter_mut() {
            state = state.wrapping_mul(1664525).wrapping_add(1013904223);
            let c = (state >> 24) as u8;
            *b = match name {
                "hex" => b"0123456789ABCDEFabcdef"[c as usize % 22],
                "digits" => 48 + c % 10,
                "lines" if c < 4 => 10,
                "space" if c < 48 => [9,10,11,12,13,32][c as usize % 6],
                "lines" | "space" => b'a' + c % 26,
                "sum" => c,
                "ascii" => c % 128,
                "nul" => 1 + c % 255,
                _ => unreachable!(),
            };
        }
        let expected = match name {
            "hex" => p.iter().all(u8::is_ascii_hexdigit) as usize,
            "digits" => p.iter().all(u8::is_ascii_digit) as usize,
            "lines" => p.iter().filter(|&&b| b==10).count(),
            "space" => p.iter().filter(|&&b| matches!(b,9..=13 | 32)).count(),
            "sum" => p.iter().map(|&b| b as usize).sum(),
            "ascii" => p.is_ascii() as usize,
            "nul" => p.iter().position(|&b| b==0).unwrap_or(N),
            _ => unreachable!(),
        };
        assert_eq!(unsafe { f(p.as_ptr()) }, expected);
        prefix.push(prefix.last().unwrap() + expected);
    }
    prefix
}

#[inline(never)]
fn scan(data: &[Page], f: F, passes: usize) -> usize {
    let mut total=0usize;
    for _ in 0..passes {
        for p in black_box(data) {
            total += unsafe { f(p.0.as_ptr()) };
        }
    }
    black_box(total)
}

fn main() {
    assert_eq!(std::mem::size_of::<Page>(), N);
    let mut data = vec![Page([0;N]); PAGES];
    println!("task,round,position,kib,passes,pages,expected,actual,ns");
    for (i,(name,f)) in TASKS.into_iter().enumerate() {
        let sums = prepare(name,&mut data,f);
        for round in 0..ROUNDS {
            for position in 0..SIZES.len() {
                let pages = SIZES[(round + i + position) % SIZES.len()];
                assert_eq!(PAGES % pages, 0);
                let passes = PAGES / pages;
                let x=&data[..pages];
                let expect=sums[pages]*passes;
                assert_eq!(scan(x,f,passes),expect); // full warmup per sample
                let t=Instant::now();
                let actual=scan(x,f,passes);
                let ns=t.elapsed().as_nanos();
                assert_eq!(actual,expect);
                println!("{name},{round},{position},{},{passes},{PAGES},{expect},{actual},{ns}",pages*4);
            }
        }
    }
}
