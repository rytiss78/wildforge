// Glass Horizon. Render deterministic mono stems offline, four bars at 120 BPM.
import { writeFileSync } from 'node:fs';
const rate = 22050, tau = 2 * Math.PI;
const roots = [38, 34, 41, 36];
const tunes = [
  [7,12,15,14,7,5], [0,7,10,5,3,7], [12,7,0,14,15,7], [19,15,12,14,7,12],
  [0,3,7,0,10,7], [15,19,14,12,7,10], [12,5,7,15,14,0], [0,12,7,3,2,0]
];
function render(name, bars, score) {
  const pcm = new Float32Array(rate * bars * 2);
  let seed = 391;
  function note(beat, length, midi, gain, voice) {
    const start = Math.round(beat * rate / 2), n = Math.round(length * rate / 2);
    const freq = 440 * 2 ** ((midi - 69) / 12);
    for (let i=0; i<n && start+i<pcm.length; i++) {
      const t=i/rate, u=i/n, a=tau*freq*t;
      let v;
      if (voice==='kick') v=Math.sin(tau*50*t+10*(1-Math.exp(-45*t)))*Math.exp(-10*t);
      else if (voice==='hat') {
        seed=(Math.imul(seed,1664525)+1013904223)>>>0;
        v=(seed/2147483648-1)*Math.exp(-6*u);
      } else if (voice==='air') v=(Math.sin(a)+Math.sin(a*1.004))*.5*Math.sin(Math.PI*u);
      else if (voice==='bass') v=(Math.sin(a)+.33*Math.sin(2*a)+.16*Math.sin(3*a))*Math.exp(-1.3*u);
      else v=Math.sin(a+1.6*Math.sin(a*2.01)*Math.exp(-9*t))*Math.exp(-3.8*u);
      pcm[start+i]+=gain*v*Math.min(1,i/90,(n-i)/320);
    }
  }
  for(let bar=0; bar<bars; bar++) score(note,bar*4,roots[bar%4],bar);
  const wav=Buffer.alloc(44+pcm.length*2);
  wav.write('RIFF'); wav.write('WAVEfmt ',8); wav.write('data',36);
  for(const [p,v] of [[4,wav.length-8],[16,16],[24,rate],[28,rate*2],[40,wav.length-44]]) wav.writeUInt32LE(v,p);
  for(const [p,v] of [[20,1],[22,1],[32,2],[34,16]]) wav.writeUInt16LE(v,p);
  let energy=0, peak=0;
  pcm.forEach((v,i)=>{peak=Math.max(peak,Math.abs(v)); energy+=v*v; wav.writeInt16LE(Math.round(32000*Math.tanh(v)),44+2*i)});
  console.log(name,pcm.length/rate,peak.toFixed(2),Math.sqrt(energy/pcm.length).toFixed(3));
  writeFileSync('native/assets/music/glass_'+name+'.wav',wav);
}
function beat(n,b,heavy) {
  for(const x of (heavy?[0,.75,2,2.5,3.5]:[0,1.5,2.75])) n(b+x,.49,0,.64,'kick');
  for(let i=0;i<8;i++) n(b+i*.5,i%4===2?.32:.12,0,i%4===2?.32:.095,'hat');
}
function bass(n,b,r,busy) {
  for(const x of (busy?[0,.75,1.5,2,2.75,3.5]:[0,1.5,3])) n(b+x,busy?.48:.98,r+(x===1.5?7:0),.48,'bass');
}
function melody(n,b,r,theme,bar) {
  const line=tunes[theme], times=theme%2?[0,.5,1.5,2.25,3,3.5]:[0,.75,1.25,2,2.5,3.5];
  times.forEach((x,i)=>{
    const pitch=r+24+line[(i+bar%4)%6];
    n(b+x,1.25,pitch,.40);
    n(b+x+.75,.8,pitch-12,.11);
  });
}
for(const heavy of [0,1]) {
  render('beat'+heavy,4,(n,b)=>beat(n,b,heavy));
  render('bass'+heavy,4,(n,b,r)=>bass(n,b,r,heavy));
}
render('air',4,(n,b,r)=>[12,19,26].forEach(x=>n(b,4,r+x,.24,'air')));
tunes.forEach((_,i)=>render('line'+i,4,(n,b,r,k)=>melody(n,b,r,i,k)));
render('boss',4,(n,b,r,k)=>{bass(n,b,r,true); melody(n,b,r-12,7,k)});
for(const hunt of [true,false]) render(hunt?'hunt':'eclipse',hunt?8:64,(n,b,r,k)=>{
  const section=Math.floor(k/8), heavy=hunt||section%2;
  if(section!==4) beat(n,b,heavy);
  bass(n,b,r,heavy);
  n(b,4,r+19,.24,'air');
  if(k%4!==3) melody(n,b,r-12,hunt?4:[7,2,0,6,3,1,5,7][section],k);
});
