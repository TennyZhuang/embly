"""Check actual executable files, including the input and output contracts."""
import hashlib, json, os, random, re, struct, subprocess, time
from pathlib import Path
from reference import SEEDS, reference

if not __debug__:
    raise RuntimeError('checks require a normal Python interpreter')
paths = {a:Path('tmp',a) for a in ('asm','rust','bl','tuned')}
rng = random.Random(0x7015)
seeds = list(SEEDS) + [1,9,10,999,1000,32767,32768,65535] + [rng.getrandbits(64) for _ in range(24)]
expected = {seed:struct.pack('<6Q',*reference(seed)) for seed in SEEDS}
bad = (0,1,7,9,31,8192)
report={}
for key,f in paths.items():
    for s in seeds:
        data=struct.pack('<Q',s)
        r=subprocess.run([f],input=data,capture_output=True,timeout=5,check=True)
        assert not r.stderr and len(r.stdout)==48 and all(struct.unpack('<6Q',r.stdout))
        assert r.stdout==expected.setdefault(s,r.stdout),(key,s)
    for n in bad:
        r=subprocess.run([f],input=bytes(n),capture_output=True,timeout=5)
        assert r.returncode==2 and not r.stdout and not r.stderr,(key,n)
    # Force the reader to handle input delivered in pieces.
    with subprocess.Popen([f],stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.PIPE) as p:
        p.stdin.write(bytes(3))
        p.stdin.flush()
        time.sleep(0.01)
        out,err=p.communicate(bytes(5),timeout=5)
        assert not p.returncode and out==expected[0] and not err
    text=subprocess.check_output(['readelf','-d',f],text=True)
    sections=subprocess.check_output(['size','-A',f],text=True)
    report[key]={'file_bytes':f.stat().st_size,
                 'text_bytes':int(re.search(r'^\.text\s+(\d+)',sections,re.M).group(1)),
                 'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),
                 'needed':re.findall(r'\(NEEDED\).*?\[(.*?)\]',text)}
print(json.dumps(dict(binaries=report,oracle={s:struct.unpack('<6Q',expected[s]) for s in SEEDS},
                      agreement=len(seeds),bad_lengths=bad,split_read=True),indent=2))
