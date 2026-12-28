"""Recompute the launch graphic directly from both captures."""
from collections import Counter
import csv
from pathlib import Path
import statistics
import sys

ARMS = ['asm', 'rust', 'blood', 'intrinsics']
SEEDS = [913, 3542]
PAIRS = [('full', x) for x in ('hex','digits','lines','space','sum','ascii','nul')] + [
    ('first',x) for x in ('hex','digits','ascii','nul')]

def load(path):
    if not __debug__: raise RuntimeError("Run without -O")
    data = {}
    for seed in SEEDS:
        with (path / f'{seed}.csv').open() as f:
            whole = list(csv.DictReader(f))
        assert len(whole)==len(PAIRS)*24*4
        for mode,task in PAIRS:
            rows = [r for r in whole if r['input']==mode and r['task']==task]
            assert len(rows)==96 and len({r['expected'] for r in rows})==1
            for i,r in enumerate(rows):
                k,j = divmod(i,4)
                assert [int(r[z]) for z in ('seed','round','position','pages')]==[seed,k,j,16384]
                assert r['arm']==ARMS[(seed+k+[0,1,3,2][j])%4]
                assert int(r['ns'])>0
                data.setdefault((mode,task,r['arm']),[]).append(int(r['ns']) / 16384)
    return data

def summary(d):
    for mode,task in PAIRS:
        a,r,b,s=[d[(mode,task,k)] for k in ARMS]
        m,x,y,z=[statistics.median(c) for c in (a,r,b,s)]
        yield dict(input=mode,task=task,asm=m,rust=x,blood=y,intrinsics=z,
                   rust_x=x/m,blood_x=y/m,intrinsics_x=z/m,
                   wins_rust=sum(i<j for i,j in zip(a,r)),wins_blood=sum(i<j for i,j in zip(a,b)),
                   wins_intrinsics=sum(i<j for i,j in zip(a,s)))
if __name__=='__main__':
    data=load(Path(sys.argv[1]))
    rows=list(summary(data))
    print("Median ns per 4 KiB page and median ratios. Wins out of 48.")
    print("input  task         asm      rust     blood  intrinsics     R/A     B/A   SIMD/A     wins vs Rust Blood SIMD")
    for d in rows:
        print(("{input:5}  {task:7} {asm:8.3f} {rust:9.3f} {blood:9.3f} {intrinsics:11.3f} {rust_x:7.2f} {blood_x:7.2f} {intrinsics_x:8.2f} {wins_rust:11} {wins_blood:5} {wins_intrinsics:5}").format(**d))
