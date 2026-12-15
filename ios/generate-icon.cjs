const fs=require('node:fs'),zlib=require('node:zlib'),path=require('node:path');
const n=1024,raw=Buffer.alloc(n*(n*3+1));
function segment(x,y,x1,y1,x2,y2,r){let t=Math.max(0,Math.min(1,((x-x1)*(x2-x1)+(y-y1)*(y2-y1))/((x2-x1)**2+(y2-y1)**2)));return (x-x1-t*(x2-x1))**2+(y-y1-t*(y2-y1))**2<r*r}
for(let y=0;y<n;y++) for(let x=0;x<n;x++){
 const i=y*(n*3+1)+1+x*3, t=(x+y)/(2*n); let c=[12+24*t,83+52*t,93+45*t];
 const book=[[512,391,315,304],[315,304,237,325],[237,325,237,700],[237,700,315,679],[315,679,512,766],[512,766,709,679],[709,679,787,700],[787,700,787,325],[787,325,709,304],[709,304,512,391],[512,391,512,766]];
 if(book.some(s=>segment(x,y,...s,17)))c=[239,251,245];
 if([[305,416,430,468],[305,491,430,543],[594,468,719,416],[594,543,719,491]].some(s=>segment(x,y,...s,10)))c=[135,222,193];
 if((x-512)**2+(y-210)**2<45**2)c=[238,198,103];
 raw[i]=c[0];raw[i+1]=c[1];raw[i+2]=c[2];
}
function crc(b){let v=0xffffffff;for(let x of b){v^=x;for(let i=0;i<8;i++)v=(v>>>1)^((v&1)?0xedb88320:0)}return (v^0xffffffff)>>>0}
function chunk(type,data){let t=Buffer.from(type),len=Buffer.alloc(4),c=Buffer.alloc(4);len.writeUInt32BE(data.length);c.writeUInt32BE(crc(Buffer.concat([t,data])));return Buffer.concat([len,t,data,c])}
const head=Buffer.alloc(13);head.writeUInt32BE(n);head.writeUInt32BE(n,4);head[8]=8;head[9]=2;
fs.writeFileSync(path.join(__dirname,'SuomiOpettaja','Assets.xcassets','AppIcon.appiconset','AppIcon.png'),Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),chunk('IHDR',head),chunk('IDAT',zlib.deflateSync(raw)),chunk('IEND',Buffer.alloc(0))]));
fs.copyFileSync(path.join(__dirname,'SuomiOpettaja','Assets.xcassets','AppIcon.appiconset','AppIcon.png'), path.join(__dirname,'SuomiOpettaja','Assets.xcassets','BrandMark.imageset','BrandMark.png'));
