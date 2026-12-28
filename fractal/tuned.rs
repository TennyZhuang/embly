#![no_std]
// Optional explicitly vectorized Rust control with the same four 8-lane rows.
use core::arch::x86_64::*;

#[no_mangle]
pub extern "C" fn tuned_mandel(seed: u64) -> u64 {
    let x0 = -2.125 + ((seed & 255) as f64) / 1024.0;
    let y0 = -1.1875 + (((seed >> 8) & 255) as f64) / 2048.0;
    let delta = 3.0 / 256.0;
    unsafe {
        let start = _mm512_add_pd(
            _mm512_setr_pd(
                0.0,
                delta,
                2.0 * delta,
                3.0 * delta,
                4.0 * delta,
                5.0 * delta,
                6.0 * delta,
                7.0 * delta,
            ),
            _mm512_set1_pd(x0),
        );
        let mut total = _mm512_setzero_si512();
        for row in (0..192).step_by(4) {
            let cy: [__m512d; 4] =
                core::array::from_fn(|r| _mm512_set1_pd(y0 + ((row + r) as f64) * delta));
            let mut cx = start;
            for _ in 0..32 {
                let mut x = [_mm512_setzero_pd(); 4];
                let mut y = [_mm512_setzero_pd(); 4];
                let mut active = [0xffu8; 4];
                for _ in 0..100 {
                    for r in 0..4 {
                        let xx = _mm512_mul_pd(x[r], x[r]);
                        let yy = _mm512_mul_pd(y[r], y[r]);
                        let xy = _mm512_mul_pd(x[r], y[r]);
                        active[r] = _mm512_mask_cmp_pd_mask::<_CMP_LE_OQ>(
                            active[r],
                            _mm512_add_pd(xx, yy),
                            _mm512_set1_pd(4.0),
                        );
                        x[r] = _mm512_maskz_add_pd(active[r], _mm512_sub_pd(xx, yy), cx);
                        y[r] = _mm512_maskz_add_pd(active[r], _mm512_add_pd(xy, xy), cy[r]);
                        total =
                            _mm512_mask_sub_epi64(total, active[r], total, _mm512_set1_epi64(-1));
                    }
                    if active.iter().all(|&a| a == 0) {
                        break;
                    }
                }
                cx = _mm512_add_pd(cx, _mm512_set1_pd(8.0 * delta));
            }
        }
        _mm512_reduce_add_epi64(total) as u64
    }
}
