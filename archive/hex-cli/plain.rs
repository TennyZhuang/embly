#![no_std]
type Page = [u8; 4096];
#[no_mangle]
pub extern "C" fn rust_lines(x: &Page) -> usize {
    x.iter().filter(|&&c| c == b'\n').count()
}
#[no_mangle]
pub extern "C" fn rust_sum(x: &Page) -> usize {
    x.iter().map(|&c| c as usize).sum()
}
#[no_mangle]
pub extern "C" fn rust_nul(x: &Page) -> usize {
    x.iter().position(|&c| c == 0).unwrap_or(x.len())
}
#[no_mangle]
pub extern "C" fn rust_digits(x: &Page) -> usize {
    x.iter().all(u8::is_ascii_digit) as usize
}
#[no_mangle]
pub extern "C" fn rust_ascii(x: &Page) -> usize {
    x.is_ascii() as usize
}

#[no_mangle]
pub extern "C" fn rust_hex(x: &Page) -> usize {
    x.iter().all(u8::is_ascii_hexdigit) as usize
}

#[no_mangle]
pub extern "C" fn rust_space(x: &Page) -> usize {
    // Includes VT (11), which Rust's is_ascii_whitespace excludes.
    x.iter().filter(|&&b| matches!(b, 9..=13 | 32)).count()
}
