const fs = require('fs'),path=require('path')
const root=__dirname
const {Resvg}= require(root+'/node_modules/@resvg/resvg-js')
const data=require('./data.json')
const base='data:image/png;base64,'+fs.readFileSync('hero.png').toString('base64')
const fg='#f7f6f2', red='#ff4024', grey='#acadaf', dark='#353639', mono='IBM Plex Mono', face='Inter Tight'
const W=2048,H=1152
let body=''
function rect(x,y,w,h,fill) {body+='<rect x="'+x+'" y="'+y+'" width="'+w+'" height="'+h+'" fill="'+fill+'"/>\n'}
function line(x,y,x1,y1,color=dark,width=1,extra=''){body+='<line x1="'+x+'" y1="'+y+'" x2="'+x1+'" y2="'+y1+'" stroke="'+color+'" stroke-width="'+width+'" '+extra+'/>\n'}
function t(x,y,s,txt,o={}) {
 let {c=fg,w=600,f=face,ls=s*(-.025),a='start',i=false}=o
 body+='<text x="'+x+'" y="'+y+'" font-family="'+f+'" font-size="'+s+'" font-weight="'+w+'" letter-spacing="'+ls+'" text-anchor="'+a+'" font-style="'+(i?'italic':'normal')+'" fill="'+c+'">'+txt+'</text>\n'
}
function label(x,y,txt,c=grey,s=22,a='start',w=500,ls=1.3){t(x,y,s,txt,{c,s,a,f:mono,w,ls})}
function logo(x,y,scale){
 body+='<g transform="translate('+x+' '+y+') scale('+scale+')" fill="'+red+'"><path d="M0 32L18 0H29L11 32Z M18 32L36 0H47L29 32Z M36 32L54 0H65L47 32Z"/></g>'
}
function cat(x,y,w){body+='<image x="'+x+'" y="'+y+'" width="'+w+'" height="'+w/3+'" xlink:href="'+base+'"/>'}
function render(name){
 let svg='<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="'+W+'" height="'+H+'" viewBox="0 0 '+W+' '+H+'">\n'+body+'</svg>'
 const options={font:{fontDirs:[root+'/font'],loadSystemFonts:false,defaultFontFamily:face}}
 fs.writeFileSync(name+'.svg',svg)
 for(const w of [W,1120,480]){const r=new Resvg(svg,{...options,fitTo:{mode:'width',value:w}});fs.writeFileSync(name+(w==W?'':'.'+w)+'.png',r.render().asPng())}
 body=''
}
const jobs=['hex','digits','lines','space','sum','nul']
const names=['Validate hex','Validate digits','Count newlines','Count whitespace','Sum bytes','Find NUL (absent)']
const fmt=(x,n=1)=>x.toLocaleString('en-US',{maximumFractionDigits:n,minimumFractionDigits:n})
const big=data.hex
rect(0,0,W,H,'#000')
cat(870,-15,1144)
logo(74,43,1)
t(157,75,46,'Project A',{w:700,ls:-1.6})
label(389,72,'/  MICROBENCHMARKS',grey,23)
t(62,229,148,'Blazing fast.',{w:800,i:true,ls:-6.6})
label(76,333,'UP TO',fg,25,'start',600,1.5)
t(187,361,98,Math.round(big.rust_x)+'×',{w:700,c:red,ls:-4})
t(437,357,47,'vs Rust',{w:500,ls:-1.2})
line(638,295,638,361,dark,2)
t(683,361,98,Math.round(big.blood_x)+'×',{w:700,c:red,ls:-4})
t(924,357,47,'vs Blood',{w:500,ls:-1.2})
label(1970,353,'HEX VALIDATION  /  4 KiB',grey,24,'end')
line(74,408,1974,408,'#454648',2)
label(75,473,'WORKLOAD')
label(476,473,'SPEEDUP VS RUST',fg)
label(1068,473,'LOG SCALE',grey,21,'end')
label(1288,473,'GAIN',grey,22,'end')
label(1518,473,'PROJECT A',red,22,'end')
label(1748,473,'RUST',grey,22,'end')
label(1974,473,'BLOOD',grey,22,'end')
for(const [i,k] of jobs.entries()){
 const r=data[k],y=543+86*i
 t(74,y+12,40,names[i],{w:500,ls:-.8})
 rect(476,y-13,592,26,'#1c1c1e')
 rect(476,y-13,592*Math.log2(r.rust_x)/8,26,red)
 t(1288,y+13,42,fmt(r.rust_x,r.rust_x<10?2:1)+'×',{w:700,a:'end',ls:-1.5})
 for(const [j,l] of ['asm','rust','blood'].entries())label(1518+230*j,y+12,fmt(r[l]),j==0?fg:'#d0d0d2',34,'end',j==0?600:400,0)
}
for(let j=0;j<=8;j+=2){
 let x=476+592*j/8
 line(x,512,x,1011,'#59595c',1,'stroke-dasharray="3,7"')
 label(x,1030,Math.pow(2,j)+'×',grey,21,'middle',400,0)
}
label(1974,1030,'MEDIAN NS PER 4 KiB    /    LOWER IS BETTER',grey,21,'end',400,1)
line(74,1063,1974,1063,'#454648',2)
label(74,1115,'HAND-TUNED SIMD   /   PLAIN RUST 1.100.1 + BLOOD 0.0.25   /   O3 · NATIVE',grey,22,'start',400,.38)
label(1974,1115,'RYZEN 7 PRO 8700GE   /   HOT CACHE   /   48 RUNS',grey,22,'end',400,.38)
render('project-a')

rect(0,0,W,H,'#000')
cat(870,-15,1144)
logo(74,43,1)
t(157,75,46,'Project A',{w:700,ls:-1.6})
label(389,72,'/  LANGUAGE TOUR',grey,23)
t(62,244,171,'Assembly.',{w:800,i:true,ls:-6.6})
t(77,353,61,'The optimizer is me.',{w:500,ls:-1.6})
label(1970,353,'LINUX  /  x86-64',grey,24,'end')
line(74,410,1974,410,'#454648',2)
label(75,478,'01',red,27)
label(140,478,'/  MIGRATE FROM RUST',fg,27)
label(74,593,'$',red,50,'start',600,0)
label(134,593,'rustc -O --emit=asm main.rs',fg,49,'start',500,0)
label(75,739,'02',red,27)
label(140,739,'/  OPTIMIZE BY HAND',fg,27)
for(const [i,op,ops] of [
 [0,'vmovdqu64','zmm8, [rdi]'],
 [1,'vpermb','zmm16, zmm8, zmm0'],
 [2,'vpcmpneqb','k1, zmm8, zmm16'],
 [3,'kortestq','k1, k1'],
 [4,'jnz','.Lhex_bad']
]){
 label(75,818+i*52,op,red,38,'start',500,0)
 label(330,818+i*52,ops,fg,38,'start',500,0)
}
line(1042,466,1042,1028,'#393939',2)
label(1122,478,'03',red,27)
label(1187,478,'/  ADD THE MISSING ROW',fg,27)
t(1120,599,56,'Hex validation',{w:600,ls:-1.4})
label(1974,594,'4 KiB',grey,28,'end')
for(const [j,l,v] of [[0,'Plain Rust',big.rust],[1,'Rust + SIMD',big.intrinsics],[2,'Assembly',big.asm]]){
 const y=715+98*j
 line(1123,y-66,1974,y-66,'#343434',2)
 t(1120,y,44,l,{w:500,ls:-1,c:j==1?red:fg})
 label(1974,y,fmt(v,2)+' ns',j==1?red:fg,41,'end',500,0)
}
line(1123,947,1974,947,'#343434',2)
t(1120,1027,47,'Speedup vs Rust + SIMD',{w:500,ls:-1.4})
t(1974,1027,72,fmt(big.intrinsics_x,2)+'×',{w:700,c:red,ls:-2,a:'end'})
line(74,1063,1974,1063,'#454648',2)
label(74,1115,'RUST 1.100.1   /   AVX-512 VBMI   /   VALID MIXED-CASE HEX',grey,22,'start',400,.38)
label(1974,1115,'RYZEN 7 PRO 8700GE   /   HOT CACHE   /   48 RUNS',grey,22,'end',400,.38)
render('assembly')
