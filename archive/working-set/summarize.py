import csv,sys,statistics as st,collections
rows=list(csv.DictReader(open(sys.argv[1])))
assert len(rows)==7*18*6
series=collections.defaultdict(list)
for row in rows:
    d={k:int(v) for k,v in row.items() if k!='task'}
    assert d['actual']==d['expected'] and d['ns']>0
    assert d['pages']==16384==d['passes']*d['kib']//4
    series[row['task'],d['kib']].append(d)
print('median ns per 4096-byte call (18 x 16384 calls)')
sizes=(4,8,32,256,4096,65536)
print('task      '+' '.join(f'{n:>8}K' for n in sizes))
for name in 'hex digits lines space sum ascii nul'.split():
    med=[]
    for n in sizes:
        r=series[name,n]
        assert sorted(x['round'] for x in r)==list(range(18))
        assert sorted(x['position'] for x in r)==sorted(list(range(6))*3)
        assert len(set(x['expected'] for x in r))==1
        med.append(st.median(x['ns']/x['pages'] for x in r))
    print(f'{name:<9} '+ ' '.join(f'{x:9.2f}' for x in med))
