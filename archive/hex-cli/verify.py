"""Independent executable checks on Linux. No nonstandard Python dependencies."""
from pathlib import Path
import os, re, subprocess as sp, time

PAGE = (b'0123456789ABCDEFabcdef' * 187)[:4096]
assert len(PAGE) == 4096
def oracle(b):
    return 2 if len(b) != 4096 else int(re.fullmatch(rb'[A-Fa-f0-9]+', b) is None)
def check(path):
    n = 0
    def outcome(p, status):
        nonlocal n
        assert (p.returncode, p.stdout, p.stderr) == (status, b'', b''), (path, status, p)
        n += 1
    def run(b):
        p = sp.run([path], input=b, capture_output=True, timeout=3)
        outcome(p, oracle(b))
    def split(chunks, eof=True):
        nonlocal n
        with sp.Popen([path], stdin=sp.PIPE, stdout=sp.PIPE, stderr=sp.PIPE, bufsize=0) as p:
            try:
                for chunk in chunks:
                    assert p.stdin.write(chunk) == len(chunk)
                    time.sleep(.015)
                if eof:
                    p.stdin.close()
                status = p.wait(timeout=2)
                actual = status, p.stdout.read(), p.stderr.read()
                assert actual == (oracle(b''.join(chunks)), b'', b''), actual
                n += 1
            finally:
                if p.poll() is None: p.kill()
    for b in [b'', b'F', PAGE[:4095], PAGE, PAGE+b'b', PAGE+b'F'*90000, b'\0'+PAGE, b'\n'+PAGE[1:], b'!'+PAGE[1:], PAGE[:-1]+b'\xff',b'\0'*4096]:
        run(b)
    for x in range(256):
        run(PAGE[:1999]+bytes([x])+PAGE[2000:])
    split([PAGE[:1],PAGE[1:12],PAGE[12:4095],PAGE[-1:]])
    split([PAGE[:2000],b'z',PAGE[2001:]])
    split([PAGE[:2048],PAGE[2048:-1]])
    split([PAGE,b'F'], eof=False)
    split([b'x'+PAGE[1:],b'a'], eof=False)
    dirfd = os.open('.',os.O_DIRECTORY|os.O_RDONLY)
    try: outcome(sp.run([path], stdin=dirfd, capture_output=True,timeout=3), 2)
    finally: os.close(dirfd)
    outcome(sp.run([path], preexec_fn=lambda: os.close(0), capture_output=True,timeout=3), 2)
    print(path, n, 'passed', flush=True)
if __name__ == '__main__':
    os.chdir(Path(__file__).resolve().parent)
    assert __debug__
    for name in ['asm','rust-3','blood-3','rust-z','blood-z','rust-bare','rust-simd-bare']:
        check('out/'+name+'.elf')
