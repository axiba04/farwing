// Independent arithmetic audit, NOT a substitute for running the Swift XCTest vectors.
// Mirrors the Swift radix-2^16 carry schedule and checks it against Node BigInt.
import assert from 'node:assert/strict';
import { createHash, createHmac, randomBytes } from 'node:crypto';
import { readFileSync } from 'node:fs';
const source = readFileSync(new URL('../Sources/FarwingProtocol/Spake2.swift', import.meta.url), 'utf8');
const hexes = [...source.matchAll(/"([0-9a-f]{64})"/g)].map(m => m[1]);
const [orderHex, inverseHex, sqrtMinusOneHex, sHex, sqrtHex] = hexes;
const P = (1n << 255n) - 19n, L = BigInt('0x' + orderHex);
assert.equal(L, 7237005577332262213973186563042994240857116359379907606001950938285454250989n);
assert.equal(BigInt('0x' + inverseHex), P - 2n);
assert.equal(BigInt('0x' + sqrtMinusOneHex), (P - 1n) / 4n);
assert.equal(BigInt('0x' + sqrtHex), (P + 3n) / 8n);
const prime = [65517, ...Array(14).fill(65535), 32767];
const ge = (a,b) => { for (let i=15;i>=0;i--) if(a[i]!==b[i]) return a[i]>b[i]; return true; };
function reduce(input) {
  const v = [...input];
  for(let round=0;round<4;round++) {
    for(let i=0;i<15;i++) { const carry=Math.floor(v[i]/65536); v[i]%=65536; v[i+1]+=carry; }
    const carry=Math.floor(v[15]/32768); v[15]%=32768; v[0]+=19*carry;
  }
  if(ge(v,prime)) { let borrow=0; for(let i=0;i<16;i++) { const n=v[i]-prime[i]-borrow; v[i]=((n%65536)+65536)%65536; borrow=n<0?1:0; } }
  return v;
}
const field = n => Array.from({length:16},(_,i)=>Number(n>>BigInt(i*16)&65535n));
const big = a => a.reduce((n,x,i)=>n+(BigInt(x)<<BigInt(i*16)),0n);
const add=(a,b)=>reduce(a.map((v,i)=>v+b[i]));
const sub=(a,b)=>reduce(a.map((v,i)=>v+2*prime[i]-b[i]));
function mul(a,b) { const p=Array(32).fill(0); for(let i=0;i<16;i++) for(let j=0;j<16;j++) p[i+j]+=a[i]*b[j]; for(let i=31;i>=16;i--) p[i-16]+=p[i]*38; return reduce(p.slice(0,16)); }
function pow(a,n) { let r=field(1n); for(let i=255n;i>=0n;i--) { r=mul(r,r); if(n>>i&1n) r=mul(r,a); } return r; }
const inv=a=>pow(a,P-2n), one=field(1n), zero=field(0n), two=field(2n);
for(let i=0;i<2000;i++) {
  const a=BigInt('0x'+randomBytes(32).toString('hex'))%P,b=BigInt('0x'+randomBytes(32).toString('hex'))%P;
  assert.equal(big(add(field(a),field(b))),(a+b)%P);
  assert.equal(big(sub(field(a),field(b))),(a-b+P)%P);
  assert.equal(big(mul(field(a),field(b))),a*b%P);
}
const d=mul(sub(zero,field(121665n)),inv(field(121666n))), sqrtI=pow(two,(P-1n)/4n);
function decode(bytes) {
  bytes=Buffer.from(bytes); const odd=(bytes[31]&128)!==0; bytes[31]&=127;
  const y=field(BigInt('0x'+Buffer.from(bytes).reverse().toString('hex'))),y2=mul(y,y),x2=mul(sub(y2,one),inv(add(mul(d,y2),one)));
  let x=pow(x2,(P+3n)/8n); if(big(mul(x,x))!==big(x2)) x=mul(x,sqrtI);
  assert.equal(big(mul(x,x)),big(x2)); if(Boolean(big(x)&1n)!==odd) x=sub(zero,x);
  return [x,y,one,mul(x,y)];
}
function plus([x,y,z,t],[xx,yy,zz,tt]) {
  const a=mul(sub(y,x),sub(yy,xx)),b=mul(add(y,x),add(yy,xx)),c=mul(mul(mul(t,d),tt),two),dd=mul(mul(z,zz),two);
  const e=sub(b,a),f=sub(dd,c),g=add(dd,c),h=add(b,a); return [mul(e,f),mul(g,h),mul(f,g),mul(e,h)];
}
function times(point,scalar) { let r=[zero,one,one,zero]; for(let bit=252n;bit>=0n;bit--) { r=plus(r,r); const next=plus(r,point); if(scalar>>bit&1n) r=next; } return r; }
function encode([x,y,z]) { const inverse=inv(z),xx=big(mul(x,inverse)),yy=big(mul(y,inverse)); const b=Buffer.from(yy.toString(16).padStart(64,'0'),'hex').reverse(); if(xx&1n) b[31]|=128; return b; }
const base=decode(Buffer.from('58'+'66'.repeat(31),'hex')),s=decode(Buffer.from(sHex,'hex'));
const h=(key,bytes)=>createHmac('sha256',key).update(bytes).digest(),sha=bytes=>createHash('sha256').update(bytes).digest(),cat=(...b)=>Buffer.concat(b);
const pw=Buffer.from('482913'),prk=h(Buffer.alloc(32),pw),info=Buffer.from('SPAKE2 pw'),first=h(prk,cat(info,Buffer.from([1]))),second=h(prk,cat(first,info,Buffer.from([2])));
const scalarPW=BigInt('0x'+cat(first,second.subarray(0,16)).toString('hex'))%L;
const scalar=BigInt('0x0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef');
const blinded=encode(plus(times(base,scalar),times(s,scalarPW)));
assert.equal(cat(Buffer.from([0x53]),blinded).toString('base64url'),'U4RCiD16QgoSMF34IPdk6PYCBsia85_hIh_OJpMPmv5p');
const peer=Buffer.from('U8Kq0pVhBFX6QktIjZNGSzxYbpJ8oK4xRCupkwHY8WKI','base64url').subarray(1);
const element=plus(decode(peer),times(s,(L-scalarPW)%L));
assert.equal(encode(times(element,L)).toString('hex'),'01'+'00'.repeat(31));
const ordered=Buffer.compare(blinded,peer)<0?cat(blinded,peer):cat(peer,blinded);
const key=sha(cat(sha(pw),sha(Buffer.from('farwing-assist-v2')),ordered,encode(times(element,scalar))));
assert.equal(key.toString('base64url'),'OVob4vdKGQYucySrjvB4H8Wxedt2WKtLRTQWYJGg-2U');
assert.equal(h(key,Buffer.from('FWAK2\nhost\nrid-1')).toString('base64url'),'7QMHMxmjXSMCjVbFGmKfNxX1o-KDYa9WaZhYSuPD2CY');
console.log('Math audit: 6,000 limb operations agree with BigInt; Android SPAKE2 message, shared key and FWAK2 vectors match. Swift execution still required.');
