"""Reproduce the chart from the complete CSVs without rebuilding the programs."""
import csv, sys, json, itertools, collections, statistics as stats
from pathlib import Path

JOBS = dict(sieve=256,heapsort=40,queens=28,collatz=5,matrix=320,mandel=2)
ARMS=('asm','rust','bl','tuned')
MASK=2**64-1

def next_seed(x):
    x = (x ^ (x>>30))*0xbf58476d1ce4e5b9 & MASK
    x = (x ^ (x>>27))*0x94d049bb133111eb & MASK
    return x ^ (x>>31)

def load(d):
    if not __debug__:
        raise RuntimeError('checks require a normal Python interpreter')
    groups=collections.defaultdict(list)
    answers=collections.defaultdict(list)
    for row in csv.DictReader((d/'timing.csv').open()):
        groups[row['task'],int(row['round'])].append(row)
    for row in csv.DictReader((d/'answers.csv').open()):
        answers[row['task'],int(row['round'])].append((int(row['seed']),int(row['value'])))
    assert set(answers)==set(groups)==set(itertools.product(JOBS,range(48)))
    result={}
    for task,n in JOBS.items():
        times={a:[] for a in ARMS}
        orders=[]
        for r in range(48):
            key=(task,r)
            rows=groups[key]
            assert [int(x['position']) for x in rows]==list(range(4))
            orders.append(tuple(x['arm'] for x in rows))
            base=int(rows[0]['seed_state'])
            assert len(answers[key])==n
            h=0
            for i,(seed,value) in enumerate(answers[key],1):
                assert seed==next_seed((base+i*0x9e3779b97f4a7c15)&MASK) and 0<value<=MASK
                h=(((h<<7)&MASK)|(h>>57))^value
            for row in rows:
                assert int(row['seed_state'])==base and int(row['digest'])==h
                assert int(row['n'])==n and int(row['ns'])>0
                times[row['arm']].append(int(row['ns'])/(1000*n))
        for start in [0,24]:
            assert set(orders[start:start+24])==set(itertools.permutations(ARMS))
        med={a:stats.median(v) for a,v in times.items()}
        wins={a:sum(x<y for x,y in zip(times['asm'],times[a])) for a in ARMS[1:]}
        result[task]=dict(**med,wins=wins,**{a+'_x':med[a]/med['asm'] for a in ARMS[1:]})
    gm={a:stats.geometric_mean(x[a+'_x'] for x in result.values()) for a in ARMS[1:]}
    sizes=json.loads((d/'cli.json').read_text())
    assert sizes['agreement']>=36 and sizes['split_read'] and len(sizes['oracle'])==4
    return dict(times=result,geomean=gm,sizes=sizes['binaries'])

if __name__=='__main__':
    data=load(Path(sys.argv[1]))
    print('Median microseconds per call, 48 balanced rounds per workload.')
    print('Speed ratios = median baseline time / median assembly time.')
    print('workload     assembly      Rust     Blood     tuned     vs Rust  vs Blood  vs tuned   wins out of 48 (R/B/T)')
    for task,v in data['times'].items():
        print(f'{task:<10}',*(f'{v[a]:9.3f}' for a in ARMS),' ',*(f"{v[a+'_x']:8.3f}x" for a in ARMS[1:]),'  ',*(v['wins'][a] for a in ARMS[1:]))
    print('Geometric means across six workloads',*(f'{a} {v:.4f}x' for a,v in data['geomean'].items()))
    print('Standalone ELF file sizes in bytes, section headers removed')
    print('workload     assembly      Rust     Blood     tuned')
    for task in JOBS:
        print(f'{task:<10}', *(f"{data['sizes'][a][task]['file_bytes']:9}" for a in ARMS))
    print('Same binaries with ordinary strip --strip-all instead')
    for task in JOBS:
        print(f'{task:<10}', *(f"{data['sizes'][a][task]['standard']:9}" for a in ARMS))
