// Standard Rust I/O and the same predicate as plain.rs.
use std::io::{stdin, Read};
use std::process::ExitCode;
fn main() -> ExitCode {
    let mut buf = [0u8; 4097];
    let mut n = 0;
    let mut input = stdin().lock();
    while n < buf.len() {
        match input.read(&mut buf[n..]) {
            Ok(0) => break,
            Ok(got) => n += got,
            Err(e) if e.kind() == std::io::ErrorKind::Interrupted => continue,
            Err(_) => return ExitCode::from(2),
        }
    }
    if n != 4096 { return ExitCode::from(2); }
    ExitCode::from((!buf[..4096].iter().all(u8::is_ascii_hexdigit)) as u8)
}
