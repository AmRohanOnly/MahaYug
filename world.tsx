import React,{useMemo,useRef} from 'react'
import {useFrame} from '@react-three/fiber'
import * as T from 'three'
import {mergeGeometries} from 'three/examples/jsm/utils/BufferGeometryUtils.js'
import {Battle,unit} from './battle'
const gold='#ffbe48',ink='#171229',stone='#544363',fire='#ff5226'
export const aura=['#68faff','#ffdf67','#ff9138','#ff5088',fire,fire,fire]
function builder(){
let parts:T.BufferGeometry[]=[]
function part(color:string,x:number,y:number,z:number,w:number,h:number,d:number,type='ball',angle=0){
let g:T.BufferGeometry=type==='box'?new T.BoxGeometry():type==='ball'?new T.SphereGeometry(.5,10,8):type==='ring'?new T.TorusGeometry(.48,.018,5,52):new T.CylinderGeometry(type==='cone'?0:type==='tier'?.32:.5,.5,1,type==='tier'?8:24)
g=g.toNonIndexed();g.scale(w,h,d).rotateZ(angle).translate(x,y,z)
let colors=new Float32Array(g.attributes.position.count*3),c=new T.Color(color)
for(let i=0;i<colors.length;i+=3)c.toArray(colors,i)
g.setAttribute('color',new T.BufferAttribute(colors,3));parts.push(g)}
return {part,finish:()=>mergeGeometries(parts)}}
function landscape(){
let {part:m,finish}=builder()
m('#8f4525',0,-.6,0,42,1.2,42,'tube')
for(let i=-10;i<=10;i++)for(let j=-10;j<=10;j++){
let x=i*2+(j%2),z=j*2
if(Math.hypot(x,z)<19.85)m(['#43374a','#4d4053','#423749','#3d354a'][Math.abs(i*17+j*31)%4],x,-.047,z,1.965,.12,1.965,'box')}
for(let i=0;i<40;i++){
let a=i*Math.PI/20,s=Math.sin(a),c=Math.cos(a)
for(let r of [5,11,18])m('#a17149',r*s,.012,r*c,.28,.02,.28,'box',a)
let x=34*s,z=34*c,h=2+1.45*Math.sin(13*a)+3*Math.cos(4*a)**8+3*Math.sin(5*a)**4
m(stone,x,h/2-3,z,4,h+6,4,'tier')
for(let j=0;j<6;j++){let w=4.8-j*.66; m(ink,x,h+j*.71-.33,z,w+.15,.13,w+.15,"tier")
m(j%2?'#bb6037':gold,x,h+j*.71,z,w,.75,w,'tier')}
for(let q=0;q<8;q++){let u=x+1.76*Math.sin(q*.7854),v=z+1.76*Math.cos(q*.7854);m("#c48650",u,h/2-1,v,.38,h+1,.38,"tube");m(gold,u,h-.72,v,.64,.37,.64,"tier");m(gold,u,.52,v,.65,.35,.65,"tier")}m(gold,x,h+4.9,z,.7,2,.7,'cone')
m('#452f58',s*48,-2,c*48,21,12+10*Math.sin(i)**2,22,'cone')
if(i%2===0){m(ink,s*21,1,c*21,1,3,1,'tier');m(gold,s*21,2.5,c*21,1.4,.4,1.4,'tube')}}
return finish()}
function model(k:number){
let {part:m,finish}=builder(),skin=['#55abdf','#467feb','#bf683a','#d58c63','#845066','#9e4148','#703449'][k],cloth=['#f89227','#faca30','#ed4923','#b81035',ink,ink,'#980029'][k]
m(skin,0,1.38,0,.82,.93,.48)
m(cloth,0,.79,0,.82,.7,.62,'tier')
for(let y of [.48,1.09,1.16])m(gold,0,y,0,y<1?.82:.65,.055,.63,'tube')
for(let i=0;i<11;i++)m(i%2?gold:ink,.33*Math.cos(i*.314),1.67-.34*Math.sin(i*.314),.245,.076,.083,.07)
for(let s of [-1,1]){
m(skin,s*.452,1.37,0,.29,.72,.32,'ball',s*.23)
m(gold,s*.39,1.62,0,.35,.22,.4,'tier')
m(gold,s*.51,1.21,0,.25,.13,.29,'tube')
m(skin,s*.52,1.06,.13,.21,.24,.25)
m(cloth,s*.235,1.18,-.29,.36,1.24,.12,'box',s*.17)}
for(let i=0;i<(k===6?10:1);i++){
let x=i===0?0:(i-5)*.39,y=i===0?1.99:2.58-.019*(i-5)**2
m(ink,x,y+.03,-.08,.47,.61,.45)
m(skin,x,y,.055,.42,.5,.4)
if(k===2)m('#ffe0b3',0,y-.09,.23,.33,.2,.21)
for(let s of [-1,1]){
m(gold,x+s*.22,y-.07,.08,.078,.15,.07)
m(k>3?fire:ink,x+s*.086,y+.026,.245,.098,.034,.024,'box',s*.18)}
m('#fff4bf',x,y+.104,.241,.036,.104,.022)
m(gold,x,y+.23,0,.47,.1,.46,'tube')
m(k===0?ink:gold,x,y+.41,0,.39,.38,.39,k===0?'ball':'tier')
m(gold,x,y+.64,0,.13,.23,.13,'cone')}
if(k<4){m(gold,0,2,-.32,1.39,1.39,1,'ring');m(gold,0,2,-.32,1.53,1.53,.8,'ring')}
return finish()}
function weapon(k:number){
let {part:m,finish}=builder()
if(k===1)m(gold,0,.43,0,.85,.85,3,'ring')
else{
m(gold,0,.28,0,.064,2.38,.064,'tube')
if(k===2)m(gold,0,1.32,0,.69,.77,.69)
else for(let i=-1;i<=1;i++){m(gold,i*.18,1.57-Math.abs(i)*.13,0,.138,.61,.14,'cone',-i*.16)}
m(gold,0,1.23,0,.46,.084,.11,'box')}
return finish()}
const bodies=Array.from({length:7},(_,i)=>model(i)),arms=bodies.map((_,i)=>weapon(i)),city=landscape()
type Actor=ReturnType<typeof unit>
function Figure({a,lobby}:{a:Actor,lobby:boolean}){
let root=useRef<T.Group>(null!),staff=useRef<T.Mesh>(null!),body=useRef<T.MeshStandardMaterial>(null!),warn=useRef<T.Mesh>(null!),bar=useRef<T.Mesh>(null!)
useFrame(({clock})=>{
let t=clock.elapsedTime,r=root.current
r.visible=a.hp>0;r.position.set(a.x,a.y+.025*Math.sin(t*(2+a.kind*.23)),a.z)
r.rotation.y=lobby?.28*Math.sin(t*.55):a.yaw
staff.current.rotation.x=a.swing>0?1.6*Math.sin(a.swing*6):.09*Math.sin(t*2)
body.current.emissive.set(a.flash>0?'#ff8055':'#000000')
for(let i=0;i<2;i++)r.children[i].rotation.x=a.run?.72*Math.sin(t*13+i*Math.PI):0
warn.current.visible=a.warn>0;warn.current.position.set(a.tx,.052,a.tz);warn.current.scale.setScalar(a.radius)
bar.current.scale.x=a.hp/a.max})
return <><group ref={root} scale={a.kind===6?1.95:1}>
{[-1,1].map(s=><group key={s} position={[s*.17,.75,0]}><mesh position={[0,-.38,0]}><capsuleGeometry args={[.115,.5,3,8]}/><meshStandardMaterial color="#482637"/></mesh></group>)}
<mesh castShadow geometry={bodies[a.kind]}><meshStandardMaterial ref={body} vertexColors roughness={.53}/></mesh>
<mesh ref={staff} geometry={arms[a.kind]} position={[-.56,1.07,.16]}><meshStandardMaterial vertexColors emissive="#914000"/></mesh>
<mesh ref={bar} visible={!lobby} position={[0,a.kind===6?3.5:2.96,0]}><boxGeometry args={[1,.06,.08]}/><meshBasicMaterial color={a.ally?'cyan':fire}/></mesh>
</group><mesh ref={warn} rotation-x={-Math.PI/2}><circleGeometry args={[1,48]}/><meshBasicMaterial transparent opacity={.53} color="red"/></mesh></>}
export const bursts:{x:number,z:number,size:number,color:string,age:number}[]=[]
export function World({game:g,hero,paused,preview}:{game:Battle|null,hero:number,paused:boolean,preview:boolean}){
let dummy=useMemo(()=>unit(hero,0,0,1,true),[hero]),dust=useRef<T.Points>(null!),effects=useRef<T.Group>(null!)
let points=useMemo(()=>Float32Array.from({length:2400},(_,i)=>i%3===1?Math.random()*15:Math.random()*50-25),[])
useFrame(({camera,clock},dt)=>{
let t=clock.elapsedTime
if(g&&!paused)for(let left=Math.min(dt,.12);left>0;left-=.016)g.tick(Math.min(.016,left))
if(g){let p=g.p,s=Math.sin(g.angle),c=Math.cos(g.angle)
camera.position.set(p.x+s*8,3.45,p.z+c*8);camera.lookAt(p.x-s*3,1.5,p.z-c*3)}
else{camera.position.set(Math.sin(t*.22)*1.35,1.36,6.1);camera.lookAt(0,1.42,0)}
dust.current.rotation.y=t*.044;dust.current.position.y=Math.sin(t)*.9
effects.current.children.forEach((o,i)=>{let b=bursts[i];o.visible=!!b&&b.age<.42;if(o.visible){b.age+=dt;o.position.set(b.x,.22,b.z);o.scale.setScalar(.1+b.size*Math.min(1,b.age*3));let mat=(o as T.Mesh).material as T.MeshBasicMaterial;mat.color.set(b.color);mat.opacity=Math.max(0,1-b.age*2.4)}})
})
return <>
<fog attach="fog" args={['#a989a2',18,64]}/>
<hemisphereLight args={['#ffe6ff','#9470bb',1.65]}/><directionalLight castShadow position={[6,10,6]} intensity={2.35} color="#ffdc92"/><directionalLight position={[-5,3,-5]} intensity={3} color="#57ddff"/>
{g?<mesh geometry={city} receiveShadow><meshStandardMaterial vertexColors/></mesh>:<group>{[0,1,2,3].map(i=><mesh key={i} position-y={-.12-i*.24}><cylinderGeometry args={[1.95+i*.34,2.08+i*.34,.24,48]}/><meshStandardMaterial color={i%2?"#433443":"#805745"}/></mesh>)}</group>}
{(g?[1.6,1.7,4,8,13,18,19.8,24]:[.92,1.05,1.5,1.6,1.93]).map(r=><mesh key={r} rotation-x={-Math.PI/2} position-y={.025}><ringGeometry args={[r,r+(r===24?7:.045),96]}/><meshBasicMaterial color={r>19?fire:gold}/></mesh>)}
<points ref={dust}><bufferGeometry><bufferAttribute attach="attributes-position" args={[points,3]}/></bufferGeometry><pointsMaterial color="#ffdb75" size={.058}/></points>
{(g?g.units:preview?[dummy]:[]).map((a,i)=><Figure key={i+'-'+a.kind} a={a} lobby={!g}/>)}
<group ref={effects}>{Array.from({length:12},(_,i)=><mesh key={i} rotation-x={-Math.PI/2}><ringGeometry args={[.92,1,64]}/><meshBasicMaterial transparent/></mesh>)}</group>
</>}

