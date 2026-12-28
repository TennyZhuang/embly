#![no_std]
// Optional same-tuning controls. Requires x86_64 with AVX-512F.
use core::arch::x86_64::*;
macro_rules! level {
    ($fn:ident, $child:ident) => {
        #[inline(always)]
        fn $fn(columns: u32, left: u32, right: u32, mut free: u32) -> u32 {
            let mut total = 0;
            while free != 0 {
                let b = free & free.wrapping_neg();
                free &= free - 1;
                let c = columns ^ b;
                let l = (left | b) << 1;
                let r = (right | b) >> 1;
                total += $child(c, l, r, c & !(l | r));
            }
            total
        }
    };
}
#[inline(always)]
fn last(_: u32, _: u32, _: u32, free: u32) -> u32 {
    (free != 0) as u32
}
level!(q9, last);
level!(q8, q9);
level!(q7, q8);
level!(q6, q7);
level!(q5, q6);
level!(q4, q5);
level!(q3, q4);
level!(q2, q3);
level!(q1, q2);
#[no_mangle]
pub extern "C" fn tuned_queens(seed: u64) -> u64 {
    q1(1023, 0, 0, 1023 ^ (1 << (seed % 10))) as u64
}
#[no_mangle]
pub extern "C" fn tuned_collatz(seed: u64) -> u64 {
    unsafe {
        let one = _mm512_set1_epi32(1);
        let step = _mm512_set1_epi32(16);
        let mut next = _mm512_add_epi32(
            _mm512_set1_epi32((seed % 1000) as i32),
            _mm512_setr_epi32(1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16),
        );
        let mut counts = [_mm512_setzero_si512(); 5];
        for _ in 0..125 {
            let mut xs = [next; 5];
            for x in xs.iter_mut() {
                *x = next;
                next = _mm512_add_epi32(next, step);
            }
            loop {
                let mut running = 0u16;
                for i in 0..5 {
                    let x = xs[i];
                    let active = _mm512_cmpgt_epu32_mask(x, one);
                    running |= active;
                    let odd = _mm512_mask_test_epi32_mask(active, x, one);
                    let a = _mm512_add_epi32(x, x);
                    let b = _mm512_add_epi32(x, one);
                    xs[i] = _mm512_mask_add_epi32(_mm512_srli_epi32::<1>(x), odd, a, b);
                    counts[i] = _mm512_mask_add_epi32(counts[i], active, counts[i], one);
                }
                if running == 0 {
                    break;
                }
            }
        }
        let sum = counts
            .into_iter()
            .fold(_mm512_setzero_si512(), |a, b| _mm512_add_epi32(a, b));
        _mm512_reduce_add_epi32(sum) as u64
    }
}
