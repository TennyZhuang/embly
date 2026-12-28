#![no_std]
#[no_mangle]
pub extern "C" fn rust_matrix(seed: u64) -> u64 {
    let mut a = [0u32; 4096];
    let mut b = [0u32; 4096];
    let mut c = [0u32; 4096];
    let mut s = seed as u32;
    for x in &mut a {
        s = s.wrapping_mul(1664525).wrapping_add(1013904223);
        *x = s >> 24;
    }
    for x in &mut b {
        s = s.wrapping_mul(1664525).wrapping_add(1013904223);
        *x = s >> 24;
    }
    for i in 0..64 {
        for k in 0..64 {
            let v = a[i * 64 + k];
            for j in 0..64 {
                c[i * 64 + j] += v * b[k * 64 + j];
            }
        }
    }
    c.iter()
        .enumerate()
        .map(|(i, &v)| v as u64 * (i as u64 + 1))
        .sum()
}
