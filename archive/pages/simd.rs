#![no_std]
// Same SIMD strategies as scans.S. Also needs AVX-512 BW, VL, VNNI and VBMI.
use core::arch::x86_64::*;
type Page = [u8; 4096];

#[inline(always)]
fn load(x: &Page, i: usize) -> __m256i {
    // All callers step through offsets 0,32,...4064 in a 4096-byte page.
    unsafe { _mm256_loadu_si256(x.as_ptr().add(i).cast()) }
}

#[no_mangle]
pub extern "C" fn simd_lines(x: &Page) -> usize {
    unsafe {
        let lf = _mm256_set1_epi8(10);
        let zero = _mm256_setzero_si256();
        let mut a = [zero; 8];
        for i in (0..4096).step_by(512) {
            for j in 0..16 {
                let v = _mm256_cmpeq_epi8(load(x, i + j * 32), lf);
                a[j % 8] = _mm256_sub_epi8(a[j % 8], v);
            }
        }
        let count = IntoIterator::into_iter(a)
            .reduce(|v, w| _mm256_add_epi8(v, w))
            .unwrap();
        let sums: [u64; 4] = core::mem::transmute(_mm256_sad_epu8(count, zero));
        sums.iter().sum::<u64>() as usize
    }
}
#[no_mangle]
pub extern "C" fn simd_sum(x: &Page) -> usize {
    unsafe {
        let ones = _mm512_set1_epi8(1);
        let mut a = [_mm512_setzero_si512(); 8];
        for i in (0..4096).step_by(2048) {
            for j in 0..32 {
                let v = _mm512_loadu_si512(x.as_ptr().add(i + j * 64).cast());
                a[j % 8] = _mm512_dpbusd_epi32(a[j % 8], v, ones);
            }
        }
        let sums = IntoIterator::into_iter(a)
            .reduce(|v, w| _mm512_add_epi32(v, w))
            .unwrap();
        _mm512_reduce_add_epi32(sums) as usize
    }
}
#[no_mangle]
pub extern "C" fn simd_nul(x: &Page) -> usize {
    unsafe {
        let mut a = [_mm256_set1_epi8(-1); 4];
        for i in (0..4096).step_by(1024) {
            for j in 0..32 {
                a[j % 4] = _mm256_min_epu8(a[j % 4], load(x, i + j * 32));
            }
        }
        let v = IntoIterator::into_iter(a)
            .reduce(|v, w| _mm256_min_epu8(v, w))
            .unwrap();
        let z = _mm256_setzero_si256();
        if _mm256_cmpeq_epi8_mask(v, z) != 0 {
            for i in (0..4096).step_by(32) {
                let mask = _mm256_cmpeq_epi8_mask(load(x, i), z);
                if mask != 0 {
                    return i + mask.trailing_zeros() as usize;
                }
            }
        }
        x.len()
    }
}
#[no_mangle]
pub extern "C" fn simd_digits(x: &Page) -> usize {
    unsafe {
        let bias = _mm256_set1_epi8(-48);
        let mut a = [_mm256_setzero_si256(); 4];
        for i in (0..4096).step_by(256) {
            for j in 0..8 {
                let offset = _mm256_add_epi8(load(x, i + j * 32), bias);
                a[j % 4] = _mm256_max_epu8(a[j % 4], offset);
            }
        }
        let v = IntoIterator::into_iter(a)
            .reduce(|v, w| _mm256_max_epu8(v, w))
            .unwrap();
        (_mm256_cmpgt_epu8_mask(v, _mm256_set1_epi8(9)) == 0) as usize
    }
}
#[no_mangle]
pub extern "C" fn simd_ascii(x: &Page) -> usize {
    unsafe {
        let mut a = [_mm256_setzero_si256(); 8];
        for i in (0..4096).step_by(256) {
            for j in 0..8 {
                a[j] = _mm256_or_si256(a[j], load(x, i + j * 32));
            }
        }
        let v = IntoIterator::into_iter(a)
            .reduce(|v, w| _mm256_or_si256(v, w))
            .unwrap();
        (_mm256_movemask_epi8(v) == 0) as usize
    }
}
const HEX: [u8; 64] = {
    let chars = b"0123456789ABCDEFabcdef";
    let mut t = [0; 64];
    t[0] = 255;
    let mut i = 0;
    while i < chars.len() {
        t[(chars[i] & 63) as usize] = chars[i];
        i += 1;
    }
    t
};

#[no_mangle]
pub extern "C" fn simd_hex(x: &Page) -> usize {
    unsafe {
        let table = _mm512_loadu_si512(HEX.as_ptr().cast());
        let mut bad = _mm512_setzero_si512();
        for offset in (0..4096).step_by(64) {
            let b = _mm512_loadu_si512(x.as_ptr().add(offset).cast());
            let expected = _mm512_permutexvar_epi8(b, table);
            bad = _mm512_ternarylogic_epi32::<0xf6>(bad, b, expected);
        }
        (_mm512_test_epi32_mask(bad, bad) == 0) as usize
    }
}

#[no_mangle]
pub extern "C" fn simd_space(x: &Page) -> usize {
    unsafe {
        let t: [u8; 16] = [32, 0, 0, 0, 0, 0, 0, 0, 0, 9, 10, 11, 12, 13, 0, 0];
        let table = _mm512_broadcast_i32x4(_mm_loadu_si128(t.as_ptr().cast()));
        let mut count = _mm512_setzero_si512();
        let ones = _mm512_set1_epi8(1);
        for offset in (0..4096).step_by(64) {
            let b = _mm512_loadu_si512(x.as_ptr().add(offset).cast());
            let expected = _mm512_shuffle_epi8(table, b);
            let mask = _mm512_cmpeq_epi8_mask(b, expected);
            count = _mm512_mask_add_epi8(count, mask, count, ones);
        }
        _mm512_reduce_add_epi64(_mm512_sad_epu8(count, _mm512_setzero_si512())) as usize
    }
}
