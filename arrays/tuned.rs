#![no_std]
// Requires AVX-512BW. Same odd-only sieve and max-heap sort as the plain
// programs, with the unrolling, byte SAD and child selection used in asm.S.
use core::arch::x86_64::*;
use core::mem::MaybeUninit;

#[no_mangle]
pub extern "C" fn tuned_sieve(seed: u64) -> u64 {
    let n = 32768 + (seed as usize & 32767);
    let end = (n + 1) >> 1;
    let padded = (end + 255) & !255;
    let mut store = MaybeUninit::<[u8; 32768]>::uninit();
    let a = store.as_mut_ptr().cast::<u8>();
    // end is in 16384..=32768, so even the last vector lies in the cleared
    // prefix. Sieve indices refer only to odd numbers from 1 through n.
    unsafe {
        a.write_bytes(0, padded);
        let mut p: usize = 3;
        while p * p <= n {
            if *a.add(p >> 1) == 0 {
                let mut j = (p * p) >> 1;
                // p <= 255 so end - 3*p cannot underflow.
                let stop = end - 3 * p;
                while j < stop {
                    *a.add(j) = 1;
                    *a.add(j + p) = 1;
                    *a.add(j + 2 * p) = 1;
                    *a.add(j + 3 * p) = 1;
                    j += 4 * p;
                }
                while j < end {
                    *a.add(j) = 1;
                    j += p;
                }
            }
            p += 2;
        }
        let zero = _mm512_setzero_si512();
        let mut count = [zero; 4];
        for i in (0..padded).step_by(256) {
            for j in 0..4 {
                let flags = _mm512_loadu_si512(a.add(i + j * 64).cast());
                count[j] = _mm512_add_epi64(count[j], _mm512_sad_epu8(flags, zero));
            }
        }
        let sum = _mm512_add_epi64(
            _mm512_add_epi64(count[0], count[1]),
            _mm512_add_epi64(count[2], count[3]),
        );
        end as u64 - _mm512_reduce_add_epi64(sum) as u64
    }
}

#[no_mangle]
pub extern "C" fn tuned_heapsort(seed: u64) -> u64 {
    let mut a = [0u32; 2048];
    let mut state = seed;
    for v in &mut a {
        state = state
            .wrapping_mul(6364136223846793005)
            .wrapping_add(1442695040888963407);
        *v = (state >> 32) as u32;
    }
    let mut start = 1024;
    let mut end = 2048;
    while end > 1 {
        let v = if start > 0 {
            start -= 1;
            a[start]
        } else {
            end -= 1;
            let last = a[end];
            a[end] = a[0];
            last
        };
        // One-based heap positions. Each iteration starts with 1 <= i <= end
        // and selects the larger child without a data-dependent branch.
        let mut i = start + 1;
        unsafe {
            while i * 2 < end {
                let left = *a.get_unchecked(2 * i - 1);
                let right = *a.get_unchecked(2 * i);
                let child = left.max(right);
                if v >= child {
                    break;
                }
                *a.get_unchecked_mut(i - 1) = child;
                i = 2 * i + usize::from(left < right);
            }
            if 2 * i == end && v < *a.get_unchecked(end - 1) {
                *a.get_unchecked_mut(i - 1) = *a.get_unchecked(end - 1);
                i = end;
            }
            *a.get_unchecked_mut(i - 1) = v;
        }
    }
    a.iter()
        .enumerate()
        .map(|(i, &v)| (i as u64 + 1) * v as u64)
        .sum()
}
