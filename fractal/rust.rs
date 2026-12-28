#![no_std]
// 256 by 192 points, exact binary fractions in the viewport.
#[no_mangle]
pub extern "C" fn rust_mandel(seed: u64) -> u64 {
    let x0 = -2.125 + ((seed & 255) as f64) / 1024.0;
    let y0 = -1.1875 + (((seed >> 8) & 255) as f64) / 2048.0;
    let mut total = 0u64;
    for row in 0..192 {
        let cy = y0 + (row as f64) * (3.0 / 256.0);
        for col in 0..256 {
            let cx = x0 + (col as f64) * (3.0 / 256.0);
            let mut x = 0.0;
            let mut y = 0.0;
            for _ in 0..100 {
                let xx = x * x;
                let yy = y * y;
                if xx + yy > 4.0 {
                    break;
                }
                let xy = x * y;
                x = (xx - yy) + cx;
                y = (xy + xy) + cy;
                total += 1;
            }
        }
    }
    total
}
