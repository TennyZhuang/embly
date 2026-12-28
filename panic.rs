#![no_std]
// Provide Rust's core bounds-check failure path without pulling in std.
#[panic_handler]
fn panic(_: &core::panic::PanicInfo<'_>) -> ! {
    extern "C" {
        fn abort() -> !;
    }
    unsafe { abort() }
}
#[no_mangle]
pub extern "C" fn rust_eh_personality() {}
