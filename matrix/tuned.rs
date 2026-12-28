#![no_std]
use core::arch::x86_64::*;

// Advance each of 16 lanes by a block of LCG steps. All constants are
// evaluated at compile time, just as in the assembly.
const fn coefficients() -> ([u32; 16], [u32; 16]) {
    let (mut mul, mut add) = ([0; 16], [0; 16]);
    let (mut a, mut b) = (1u32, 0u32);
    let mut i = 0;
    while i < 16 {
        a = a.wrapping_mul(1664525);
        b = b.wrapping_mul(1664525).wrapping_add(1013904223);
        mul[i] = a;
        add[i] = b;
        i += 1;
    }
    (mul, add)
}
#[no_mangle]
pub extern "C" fn tuned_matrix(seed: u64) -> u64 {
    unsafe {
        let z = _mm512_setzero_si512();
        let mut data = [z; 512];
        const C: ([u32; 16], [u32; 16]) = coefficients();
        let mul = _mm512_loadu_si512(C.0.as_ptr().cast());
        let add = _mm512_loadu_si512(C.1.as_ptr().cast());
        let mut v = _mm512_add_epi32(_mm512_mullo_epi32(_mm512_set1_epi32(seed as i32), mul), add);
        for dst in &mut data {
            *dst = _mm512_srli_epi32(v, 24);
            v = _mm512_add_epi32(
                _mm512_mullo_epi32(v, _mm512_set1_epi32(C.0[15] as i32)),
                _mm512_set1_epi32(C.1[15] as i32),
            );
        }
        let mut wt = _mm512_setr_epi32(1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16);
        let mut even = z;
        let mut odd = z;
        let a = data.as_ptr().cast::<i32>();
        for i in (0..64).step_by(4) {
            let mut rows = [[z; 4]; 4];
            for k in 0..64 {
                for r in 0..4 {
                    let x = _mm512_set1_epi32(*a.add((i + r) * 64 + k));
                    for j in 0..4 {
                        rows[r][j] = _mm512_dpwssd_epi32(rows[r][j], x, data[256 + k * 4 + j]);
                    }
                }
            }
            for row in rows {
                for c in row {
                    even = _mm512_add_epi64(even, _mm512_mul_epu32(c, wt));
                    odd = _mm512_add_epi64(
                        odd,
                        _mm512_mul_epu32(_mm512_srli_epi64(c, 32), _mm512_srli_epi64(wt, 32)),
                    );
                    wt = _mm512_add_epi32(wt, _mm512_set1_epi32(16));
                }
            }
        }
        _mm512_reduce_add_epi64(_mm512_add_epi64(even, odd)) as u64
    }
}
