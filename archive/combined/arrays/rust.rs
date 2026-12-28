// Count primes <= 32768 + (seed mod 32768).
// Cell i flags the odd integer 2*i+1. Skip 1 and include 2 instead.
#[no_mangle]
pub extern "C" fn rust_sieve(seed: u64) -> u64 {
    let n = 32768 + (seed as usize & 32767);
    let end = (n + 1) >> 1;
    let mut a = [0u8; 32768];
    let mut p = 3;
    while p * p <= n {
        if a[p >> 1] == 0 {
            let mut j = (p * p) >> 1;
            while j < end {
                a[j] = 1;
                j += p;
            }
        }
        p += 2;
    }
    end as u64 - a[..end].iter().map(|&x| x as u64).sum::<u64>()
}

// Floyd heap construction and repeated extraction of the unsigned maximum.
// Each result contributes to a position-sensitive 64-bit checksum.
#[no_mangle]
pub extern "C" fn rust_heapsort(seed: u64) -> u64 {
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
        let mut i = start;
        while 2 * i + 1 < end {
            let mut j = 2 * i + 1;
            if j + 1 < end && a[j] < a[j + 1] {
                j += 1;
            }
            if v >= a[j] {
                break;
            }
            a[i] = a[j];
            i = j;
        }
        a[i] = v;
    }
    a.iter()
        .enumerate()
        .map(|(i, &v)| (i as u64 + 1) * v as u64)
        .sum()
}
