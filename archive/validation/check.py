"""Read-only, for the original captured ELF and two launch runs."""
from pathlib import Path
import hashlib,sys,subprocess,re,collections,csv,statistics
if not __debug__: raise RuntimeError('Assertions required')
src=Path(sys.argv[1]) if len(sys.argv)>1 else Path(__file__).resolve().parents[1]/'pages'
elf=src/'tmp/bench'
digest=hashlib.sha256(elf.read_bytes()).hexdigest()
print("ELF SHA256",digest)
assert digest=='e4fc41fcbc58a05c8013191f2661d2ad4d321648915cf6403d752089017b3ecc'
def out(*argv): return subprocess.check_output([*argv,str(elf)],text=True)
def dis(a,b):
    text=out('objdump','-d','-Mintel','--no-show-raw-insn',f'--start-address={a}',f'--stop-address={b}')
    return {int(i,16):' '.join(x.split()) for i,x in re.findall(r'^\s*([0-9a-f]+):\s*(.+)$',text,re.M)}
sym={s:(int(a,16),int(n,16)) for a,n,t,s in re.findall(r'^([0-9a-f]+) ([0-9a-f]+) ([Tt]) (.*)$',out('nm','-S'),re.M)}
rel={int(i,16):int(a,16) for i,a in re.findall(r'^([0-9a-f]+)\s+\S+\s+R_X86_64_RELATIVE\s+([0-9a-f]+)\s*$',out('readelf','-rW'),re.M)}
for slot,tail in [(0x6e1d8,'7Instant3now'),(0x6e1e0,'7Instant7elapsed')]:
    assert any(v[0]==rel[slot] and s.endswith(tail) for s,v in sym.items())
d=dis(0x17d90,0x1bb8f)
for a,expected in {0x1ba19:'mov r12,rsi',0x1ba1f:'call QWORD PTR [rip+0x527b3] # 6e1d8',0x1ba38:'test r13b,0x1',0x1ba3c:'je 1baf3',0x1bb1e:'mov QWORD PTR [rsp+0x10],0x8',0x1bb2c:'mov r14,QWORD PTR [rsp+0x10]',0x1bb36:'mov r13,QWORD PTR [rsp+0x8]',0x1bb40:'mov rdi,r13',0x1bb43:'call r12',0x1bb46:'add r15,rax',0x1bb49:'add r13,0x1000',0x1bb50:'dec r14',0x1bb53:'jne 1bb40',0x1bb55:'jmp 1bb03',0x1bb08:'add rbx,r15',0x1bb0b:'inc rbp',0x1bb0e:'cmp rbp,QWORD PTR [rsp+0x28]',0x1bb13:'je 1ba87',0x1ba8c:'call QWORD PTR [rip+0x5274e] # 6e1e0',0x1baa4:'imul rax,QWORD PTR [rsp+0x28]',0x1baaf:'cmp QWORD PTR [rsp+0x20],rax',0x1bab4:'jne 1bb57'}.items():assert d[a].startswith(expected),(hex(a),d[a])
assert [a for a,x in d.items() if x.startswith('call 1ba00 ')]==[0x18f7c,0x18f92,0x18fa8,0x18fbe,0x190ab,0x1929d,0x1947e,0x19657]
print("Timer, eight calls per batch, 4096-byte stride, loop and sum check present.")
names='hex digits lines space sum ascii nul'.split()
print('kernel   offset   distinct  load B  RIP B  data loads  ns/page  GB/s')
data=collections.defaultdict(list)
for seed in [913,3542]:
    state=seed
    seq=[]
    for i in range(32768):
        state=(1664525*state+1013904223)&0xffffffff
        seq.append(state>>24)
    wants={'hex':8,'digits':8,'ascii':8,'sum':sum(seq),'lines':sum(v<4 for v in seq),'space':sum(v<48 for v in seq),'nul':32768}
    rows=list(csv.DictReader((src/'results'/f'{seed}.csv').open()))
    assert len(rows)==1056
    for r in rows:
        mode=r['input']; name=r['task']
        assert mode in ('full','first')
        assert int(r['pages'])==16384 and int(r['seed'])==seed
        assert int(r['expected'])==2048*(wants[name] if mode=='full' else 0)
        if r['arm']=='asm': data[mode,name].append(int(r['ns'])/16384)
for index,name in enumerate(names):
    a,n=sym['asm_'+name]
    assert rel[0x6be18+index*0x50]==a
    table=out('objdump','-s','-j','.data.rel.ro',f'--start-address={0x6be10+80*index}',f'--stop-address={0x6be18+80*index}')
    assert '00000000 00000000' in table
    code=dis(a,a+n)
    # Follow the full-input path. Early rejection and the NUL rescan never fire
    # because validation pages are all valid and NUL search pages have no zero.
    ins=list(code); pc=0; base=0; loaded=[]; rip=0; limit=None
    for _ in range(2000):
        addr=ins[pc]; x=code[addr];pc+=1
        if x.startswith('lea '):
            assert x in ['lea rsi,[rdi+0x1000]','lea rdx,[rdi+0x1000]']
            limit=base+4096
        if x.startswith('add rdi,'):base+=int(x.split(',')[1],0)
        if 'MMWORD PTR [' in x and not 'nop ' in x:
            m=re.search(r'([XYZ])MMWORD PTR \[(rdi|rip)(\+0x[0-9a-f]+)?\]',x)
            assert m,x
            width={'X':16,'Y':32,'Z':64}[m[1]]
            if m[2]=='rip':rip+=width
            else:loaded.append((base+int(m[3] or '0',0),width))
        if x.startswith('j'):
            assert x.startswith('jne ')
            dest=int(x.split()[1],16)
            if dest<addr:
                assert code[ins[pc-2]] in ('cmp rdi,rsi','cmp rdi,rdx')
                if base!=limit:pc=ins.index(dest)
            else:assert name in ['digits','ascii','hex','nul']
        if x=='ret':break
    else: raise RuntimeError('no return')
    coverage=collections.Counter(i for start,size in loaded for i in range(start,start+size))
    assert set(coverage)==set(range(4096))
    extra={'digits':32,'ascii':32,'hex':64}.get(name,0)
    assert all(coverage[i]==1+(i<extra) for i in coverage)
    assert base==limit==4096
    assert len(data['full',name])==48
    ns=statistics.median(data['full',name])
    print(f'{name:7} {a:7x} {len(coverage):9} {sum(coverage.values()):7} {rip:6} {len(loaded):11} {ns:8.3f} {4096/ns:6.1f}')
print('Independent expected totals verified on both seeds, all 2112 CSV rows.')
print('GB/s counts logical page bytes. RIP B counts additional constant-operand widths.')
