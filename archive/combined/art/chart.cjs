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
const jobs=['mandel','collatz','matrix','heapsort','queens','sieve']
const names=['Mandelbrot','Collatz','Matrix multiply','Heapsort','10 queens','Prime sieve']
const fmt=(x,n=2)=>x.toLocaleString('en-US',{maximumFractionDigits:n,minimumFractionDigits:n})
const us=(x)=>fmt(x,x>=1000?1:2)
function header(name){
 rect(0,0,W,H,'#000')
 cat(870,-15,1144)
 logo(74,43,1)
 t(157,75,46,'Project A',{w:700,ls:-1.6})
 label(389,72,'/  '+name,grey,23)
}
header('BENCHMARKS')
t(62,229,148,'Blazing fast.',{w:800,i:true,ls:-6.6})
label(75,312,'GEO',grey,23,'start',500,1.3)
label(75,346,'MEAN',grey,23,'start',500,1.3)
t(173,358,94,fmt(data.geomean.rust)+'×',{w:700,c:red,ls:-3.8})
t(463,353,46,'vs Rust',{w:500,ls:-1.2})
line(671,297,671,360,dark,2)
t(718,358,94,fmt(data.geomean.bl)+'×',{w:700,c:red,ls:-3.8})
t(1007,353,46,'vs Blood',{w:500,ls:-1.2})
line(1252,297,1252,360,dark,2)
t(1300,355,81,fmt(data.sizes.asm.file_bytes,0)+' B',{w:700,c:red,ls:-3})
label(1970,319,'ONE LINUX BINARY',fg,25,'end',500,1.2)
label(1970,354,'ALL SIX TESTS',grey,24,'end',400,1.2)
line(74,408,1974,408,'#454648',2)
label(75,473,'WORKLOAD')
label(476,473,'SPEEDUP VS RUST',fg)
label(1068,473,'LOG SCALE',grey,21,'end')
label(1270,473,'GAIN',grey,22,'end')
label(1500,473,'PROJECT A',red,22,'end')
label(1735,473,'RUST',grey,22,'end')
label(1974,473,'BLOOD',grey,22,'end')
const lg=Math.max(1,Math.ceil(Math.log2(Math.max(...jobs.map(k=>data.times[k].rust_x)))))
const lo=Math.min(0,Math.floor(Math.log2(Math.min(...jobs.map(k=>data.times[k].rust_x)))))
const xpos=j=>476+592*(j-lo)/(lg-lo)
for(const [i,k] of jobs.entries()){
 const r=data.times[k],y=543+86*i
 t(74,y+12,40,names[i],{w:500,ls:-.8})
 rect(476,y-13,592,26,'#1c1c1e')
 const end=xpos(Math.log2(r.rust_x))
 rect(Math.min(xpos(0),end),y-13,Math.abs(end-xpos(0)),26,r.rust_x>=1?red:grey)
 t(1270,y+13,42,fmt(r.rust_x)+'×',{w:700,a:'end',ls:-1.5})
 for(const [j,l] of ['asm','rust','bl'].entries())label([1500,1735,1974][j],y+12,us(r[l]),j==0?fg:'#d0d0d2',34,'end',j==0?600:400,0)
}
for(let j=lo;j<=lg;j++){
 let x=xpos(j)
 line(x,512,x,1011,'#59595c',1,'stroke-dasharray="3,7"')
 label(x,1030,Math.pow(2,j)+'×',grey,21,'middle',400,0)
}
label(1974,1030,'MEDIAN µs PER CALL    /    LOWER IS BETTER',grey,21,'end',400,1)
line(74,1063,1974,1063,'#454648',2)
label(74,1115,'HAND-TUNED   /   PLAIN RUST 1.100.1 + BLOOD 0.0.25   /   O3 · NATIVE',grey,22,'start',400,.38)
label(1974,1115,'RYZEN 7 PRO 8700GE   /   ONE CORE   /   48 ROUNDS',grey,22,'end',400,.38)
render('project-a')
header('LANGUAGE TOUR')
t(62,244,171,'Assembly.',{w:800,i:true,ls:-6.6})
t(77,353,61,'The optimizer is me.',{w:500,ls:-1.6})
label(1970,353,'LINUX  /  x86-64  /  AVX-512',grey,24,'end')
line(74,410,1974,410,'#454648',2)
label(75,478,'01',red,27)
label(140,478,'/  MIGRATE FROM RUST',fg,27)
label(74,592,'$',red,50,'start',600,0)
label(134,592,'rustc -O --emit=asm main.rs',fg,49,'start',500,0)
label(75,732,'02',red,27)
label(140,732,'/  OPTIMIZE BY HAND',fg,27)
for(const [i,op,ops] of [
 [0,'cmp','esi, edx'],
 [1,'cmovb','esi, edx'],
 [2,'adc','ecx, 0'],
 [3,'cmp','esi, edi'],
 [4,'jbe','.Lstore']
]){
 label(75,813+i*52,op,red,38,'start',500,0)
 label(264,813+i*52,ops,fg,38,'start',500,0)
}
line(1004,466,1004,1028,'#393939',2)
label(1072,478,'03',red,27)
label(1137,478,'/  TUNE THE RUST VERSION TOO',fg,27)
label(1072,561,'WORKLOAD')
label(1690,561,'ASSEMBLY',grey,22,'end')
label(1974,561,'TUNED RUST',grey,22,'end')
for(const [j,k] of jobs.entries()){
 const y=623+61*j,r=data.times[k]
 line(1072,y-42,1974,y-42,'#343434',2)
 t(1070,y,35,names[j],{w:500,ls:-.65})
 for(const [x,a] of [[1690,'asm'],[1974,'tuned']])
   label(x,y,fmt(r[a],r.asm<10?3:2),r[a]<=Math.min(r.asm,r.tuned)?red:fg,33,'end',500,0)
}
line(1072,956,1974,956,'#343434',2)
t(1070,1025,43,'Speedup vs tuned Rust',{w:500,ls:-1})
t(1974,1025,71,fmt(data.geomean.tuned)+'×',{w:700,c:red,ls:-2,a:'end'})
line(74,1063,1974,1063,'#454648',2)
label(74,1115,'HEAPSORT   /   SELECT THE LARGER CHILD WITHOUT BRANCHING',grey,22,'start',400,.38)
label(1974,1115,'MEDIAN µs   /   GEOMETRIC MEAN OF SIX SPEEDUPS',grey,22,'end',400,.38)
render('assembly')
