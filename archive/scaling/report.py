import csv,sys,statistics
rows=list(csv.DictReader(open(sys.argv[1])))
assert len(rows)==36*32
print("median ns per call (32 KiB hot set, balanced total bytes per batch)")
print("task          512       1024       2048       4096     4k/1k   4k GB/s")
for t in "empty load sum lines digits hex space ascii nul".split():
 vals=[]
 for n in (512,1024,2048,4096):
  a=[r for r in rows if r['task']==t and int(r['length'])==n]
  assert {int(r['round']) for r in a}==set(range(32)) and len({r['checksum'] for r in a})==1
  assert all(int(r['calls'])*n==134217728 and int(r['ns'])>0 for r in a)
  vals.append(statistics.median(int(r['ns'])/int(r['calls']) for r in a))
 print(f'{t:7}',*(f'{x:10.3f}' for x in vals),f'{vals[-1]/vals[1]:8.2f}',f'{4096/vals[-1]:9.1f}' if t!='empty' else '       -')
