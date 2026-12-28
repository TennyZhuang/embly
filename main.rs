// The one-command migration demo. The benchmark uses driver.rs instead.
#![allow(unused_attributes)]
#[path = "arrays/rust.rs"]
mod arrays;
#[path = "classics/rust.rs"]
mod classics;
#[path = "fractal/rust.rs"]
mod fractal;
#[path = "matrix/rust.rs"]
mod matrix;

fn main() {
    let seed: u64 = std::env::args()
        .nth(1)
        .unwrap_or_default()
        .parse()
        .unwrap_or(0);
    for f in [
        arrays::rust_sieve,
        arrays::rust_heapsort,
        classics::rust_queens,
        classics::rust_collatz,
        matrix::rust_matrix,
        fractal::rust_mandel,
    ] {
        println!("{}", f(seed));
    }
}
