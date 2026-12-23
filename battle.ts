export const heroes=['Shiva','Vishnu','Hanuman','Durga']
export const powers=['Third Eye Blast','Divine Shield','Mighty Leap','Shakti Blast']
export const fresh={hero:0,xp:0,gold:100,gems:0,rank:0,wins:0,kills:0,claimed:false,sound:true,low:false,elixirs:0}
export function unit(kind:number,x:number,z:number,hp:number,ally=false){
return {kind,x,z,hp,max:hp,ally,y:0,v:0,yaw:0,run:false,swing:0,flash:0,cd:1,warn:0,tx:0,tz:0,radius:0}}
type Actor=ReturnType<typeof unit>
export const dist=(a:Actor,b:Actor)=>Math.hypot(a.x-b.x,a.z-b.z)
function move(a:Actor,x:number,z:number,d:number){
let len=Math.hypot(x,z)
if(len){a.x+=x*d/len;a.z+=z*d/len;a.yaw=Math.atan2(x,z);a.run=true}
let k=Math.max(1,Math.hypot(a.x,a.z)/19);a.x/=k;a.z/=k}
export class Battle{
p:Actor;units:Actor[];time=0;wave=1;end='';angle=0;lock=false;keys=new Set<string>();shield=0;dash=0;special=0;energy=0;pots=2;combo=0;last=-1;intro=2;rage=0
fx=(a:Actor,label:string,size:number)=>{}
save:typeof fresh; constructor(save:typeof fresh){this.save=save;
let h=save.hero
this.p=unit(h,0,10,[210,175,190,150][h]+10*Math.floor(save.xp/100),true)
this.p.yaw=Math.PI;this.p.cd=0;this.pots+=save.elixirs
this.units=[this.p,unit((h+1)%4,-3,11,135,true),unit(4,-4,0,65),unit(4,4,0,65),unit(5,0,-6,85)]}
get enemies(){return this.units.filter(a=>!a.ally&&a.hp>0)}
nearest(a:Actor){return this.units.filter(b=>b.ally!==a.ally&&b.hp>0).sort((b,c)=>dist(a,b)-dist(a,c))[0]}
hurt(a:Actor,n:number){
if(a===this.p&&(this.shield>0||this.dash>0||a.y>.75))return
a.hp=Math.max(0,a.hp-n);a.flash=.14;this.fx(a,'−'+n,0)
if(!a.hp&&!a.ally)this.save.kills++}
act(key:string){
if(this.end||this.intro>0)return
let p=this.p,h=p.kind,t=this.nearest(p)
if(key==='f')this.lock=!this.lock
if(key===' '&&!p.y)p.v=8
if(key==='1'&&this.pots&&p.hp<p.max){this.pots--;p.hp=Math.min(p.max,p.hp+75);this.fx(p,'Heal',2)}
if(key==='shift'&&this.dash<=-.75)this.dash=.23
if(!t||p.cd>0)return
let range=3.7,n=0,delay=.32
if(key==='light'){this.combo=this.time-this.last<.85?(this.combo+1)%3:0;this.last=this.time;n=[16,14,21,20][h]+this.combo*4;if(h===1)range=12}
if(key==='heavy'){n=39;delay=.76;range=h===0?7:4.8}
if(key==='q'&&this.special<=0){this.special=5;range=9;n=[52,27,55,65][h];if(h===1)this.shield=3;if(h===2){move(p,t.x-p.x,t.z-p.z,Math.min(6,Math.max(0,dist(p,t)-2)));p.v=7}}
if(key==='r'&&this.energy>=100){this.energy=0;range=26;n=105;this.shield=h===1?7:1.5;if(h===2)this.rage=6}
if(!n)return
p.cd=delay;p.swing=delay;p.yaw=Math.atan2(t.x-p.x,t.z-p.z)
this.fx(p,'',range)
for(let b of this.enemies)if(dist(p,b)<=range&&(key!=='light'||b===t)){
this.hurt(b,Math.round(n*(1+.12*this.save.rank)*(this.rage>0?1.7:1)))
if(key!=='r')this.energy=Math.min(100,this.energy+14)}}
tick(dt:number){
if(this.end)return
this.time+=dt;this.intro-=dt;if(this.intro>0)return
this.special-=dt;this.dash-=dt;this.shield-=dt;this.rage-=dt
let p=this.p,t=this.nearest(p),k=(s:string)=>+this.keys.has(s)
if(this.lock&&t)this.angle=Math.atan2(p.x-t.x,p.z-t.z)
let c=Math.cos(this.angle),s=Math.sin(this.angle),x=k('d')-k('a'),z=k('s')-k('w')
for(let a of this.units){
a.run=false;a.cd-=dt;a.flash-=dt;a.swing-=dt
a.y=Math.max(0,a.y+(a.v-=20*dt)*dt)
if(!a.hp)continue
if(a===p){if(this.dash>0&&!x&&!z)z=1
move(p,x*c+z*s,z*c-x*s,dt*(this.dash>0?21:6+p.kind*.45))
for(let key of ['light','heavy'])if(k(key))this.act(key)
continue}
let b=a.ally?this.nearest(a):p
if(!b)continue
let boss=a.kind===6,phase=boss?1+ +(a.hp<=a.max*.66)+ +(a.hp<=a.max*.33):1
if(a.warn>0){
a.warn-=dt;if(a.warn<=0){a.swing=.45;this.fx({...a,x:a.tx,z:a.tz},'',a.radius)
for(let u of this.units)if(u.ally&&u.hp&&Math.hypot(u.x-a.tx,u.z-a.tz)<a.radius)this.hurt(u,boss?16+phase*5:10)
a.cd=boss?1.55-phase*.28:1.45}continue}
let d=dist(a,b)
if(a.ally&&dist(a,p)>9&&d>4)b=p
if(dist(a,b)>(a.kind===5?10:boss?4:2.3))move(a,b.x-a.x,b.z-a.z,dt*(a.ally?6:2+phase))
else if(a.cd<=0&&a.ally!==b.ally){
a.yaw=Math.atan2(b.x-a.x,b.z-a.z)
if(a.ally){a.swing=.35;this.hurt(b,8);a.cd=1}
else{a.warn=boss?.95-phase*.1:.86;a.tx=b.x;a.tz=b.z;a.radius=boss?2.7+phase*.52:2.1}}
}
if(!p.hp)this.end='Defeat'
else if(!this.enemies.length){
if(++this.wave===2){this.units.push(unit(5,0,-8,165),unit(4,6,-4,90));this.intro=1.3}
else if(this.wave===3){this.units.push(unit(6,0,-10,610));this.intro=2.5;this.lock=true}
else {this.end='Victory';this.save.wins++;this.save.gold+=150;this.save.xp+=100;this.save.gems+=5}
}
}}

