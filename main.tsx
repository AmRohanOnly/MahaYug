import React,{useEffect,useState} from 'react'
import {createRoot} from 'react-dom/client'
import {Canvas} from '@react-three/fiber'
import {create} from 'zustand'
import {Battle,fresh,heroes,powers} from './battle'
import {World,aura,bursts} from './world'
import './style.css'
let data={...fresh},offline=false
try{Object.assign(data,JSON.parse(localStorage.mahayuga||'{}'))}catch{offline=true}
function save(){try{localStorage.mahayuga=JSON.stringify(data)}catch{offline=true}}
const useGame=create<{game:Battle|null,page:string}>(()=>({game:null,page:''}))
function page(page:string){useGame.getState().game?.keys.clear();useGame.setState({page})}
let audio:AudioContext
function tone(f:number){
if(!data.sound)return
audio??=new AudioContext()
let o=audio.createOscillator(),v=audio.createGain(),t=audio.currentTime
o.frequency.setValueAtTime(f,t);o.frequency.exponentialRampToValueAtTime(f*.25,t+.25)
v.gain.setValueAtTime(.1,t);v.gain.exponentialRampToValueAtTime(.001,t+.32)
o.connect(v).connect(audio.destination);o.start();o.stop(t+.33)}
function start(){
tone(440);let game=new Battle(data)
game.fx=(a,label,size)=>{
if(size){bursts.unshift({x:a.x,z:a.z,size,color:aura[a.kind],age:0});bursts.length=Math.min(12,bursts.length);tone(a.ally?240:95)}
else{let el=document.createElement('strong');el.textContent=label;el.style.left=42+Math.random()*16+'%';el.style.color=a.ally?'salmon':'gold';document.body.append(el);setTimeout(()=>el.remove(),600)}}
useGame.setState({game,page:''})}
const help='WASD move · Drag to look · Hold left / right mouse for light / heavy · Shift dodge · Space jump · F lock · Q skill · R ultimate · 1 heal · Esc pause'
function portrait(i:number){return <i className="portrait" style={{backgroundPosition:((1158+i*78)/1528*100)+'% '+(391/820*100)+'%'}}/>}
function App(){
const [model,show]=useState(false)
let {game:g,page:panel}=useGame(),[,refresh]=useState(0),h=data.hero
function update(){save();refresh(x=>x+1)}
useEffect(()=>{
let saved=false;let timer=setInterval(()=>{if(g){if(g.end&&!saved){save();saved=true;}refresh(x=>x+1)}},80)
function down(e:KeyboardEvent){let k=e.key.toLowerCase()
if(k==='escape'&&!e.repeat){page(panel?'':g?'Paused':'Settings');return}
if(!g||panel)return
if(k===' ')e.preventDefault()
g.keys.add(k);if(!e.repeat)g.act(k)}
function up(e:KeyboardEvent){g?.keys.delete(e.key.toLowerCase())}
function blur(){if(g&&!g.end)page('Paused')}
window.addEventListener('keydown',down);window.addEventListener('keyup',up);window.addEventListener('blur',blur)
return ()=>{clearInterval(timer);window.removeEventListener('keydown',down);window.removeEventListener('keyup',up);window.removeEventListener('blur',blur)}
},[g,panel])
let boss=g?.enemies.find(a=>a.kind===6)
function control(key:string,label:string){return <button onPointerDown={e=>{e.currentTarget.setPointerCapture(e.pointerId);g?.keys.add(key);g?.act(key)}} onLostPointerCapture={()=>g?.keys.delete(key)}>{label}</button>}
return <>
<div className="scene" onContextMenu={e=>e.preventDefault()} onPointerDown={e=>{if(g&&!panel){e.currentTarget.setPointerCapture(e.pointerId);if(e.pointerType==='mouse')g.keys.add(e.button===2?'heavy':'light')}}}
onPointerMove={e=>{if(g&&e.buttons&&!panel&&!g.lock)g.angle-=e.movementX*.007}}
onLostPointerCapture={()=>{g?.keys.delete('light');g?.keys.delete('heavy')}}>
<Canvas shadows={!data.low} dpr={data.low?.75:1.35} camera={{fov:44,far:120}}><World game={g} hero={h} paused={!!panel} preview={model}/></Canvas></div>
{offline&&<small>Saving unavailable</small>}
{!g?<main inert={!!panel}><svg width="0" height="0"><filter id="alpha"><feComponentTransfer><feFuncA type="linear" slope="1.55" intercept="-.54"/></feComponentTransfer></filter></svg>
<header>{portrait(h)}<div>Guardian　♛<br/>Lv. {1+Math.floor(data.xp/100)} · {data.xp} XP</div><aside>◉ {data.gold}　<span>◆ {data.gems}</span>　<button aria-label="Settings" onClick={()=>page('Settings')}>⚙</button></aside></header>
<div className="logo" aria-label="Mahayuga Gods vs Ravana"/>
{!model&&<div key={h} className="heroArt" style={{backgroundPosition:h*100/3+'% center'}}/>}
<nav><button className="play" onClick={start}>⚔　Play　›</button>
{['Character','Upgrades','Inventory','Quests','Store'].map((n,i)=><button key={n} onClick={()=>page(n)}><b>{['♜','⟰','♟','☷','⚖'][i]}</b>{n}</button>)}</nav>
<section><h2>{heroes[h]}</h2><em>{['Tank','Protector','Berserker','Warrior'][h]}</em><button onClick={()=>show(!model)}>{model?'View artwork':'View 3D model'}</button></section>
<div className="select">Select a Hero<div>{heroes.map((name,i)=><button aria-label={name} key={name} className={h===i?'chosen':''} onClick={()=>{data.hero=i;update()}}>{portrait(i)}</button>)}</div></div>
<article><h2>The Fall of Lanka</h2>Stage 1<button className="play" onClick={start}>Start Mission　›</button></article>
</main>:<>
<div className="hud">{portrait(h)}{heroes[h]}　{g.p.hp} / {g.p.max}<meter value={g.p.hp} max={g.p.max}/><progress value={g.energy} max="100"/>{g.shield>0?'Shield active':g.lock?'Locked':'Free camera'}{g.units.slice(1).filter(a=>a.ally).map(a=><div className='friend' key={a.kind}>{portrait(a.kind)}{heroes[a.kind]}<meter value={a.hp} max={a.max}/></div>)}</div><div className='radar'><div style={{transform:'rotate('+(-g.angle)+'rad)'}}>{g.units.filter(a=>a.hp).map((a,i)=><i key={i} style={{left:50+2.35*a.x+'%',top:50+2.35*a.z+'%',background:a===g.p?'white':a.ally?'cyan':'red'}}/>)}</div>Defeat Ravana</div>
<aside><button onClick={()=>page('Paused')}>Ⅱ</button></aside>
<center>{boss?'RAVANA　 •　 PHASE '+(boss.hp>402?1:boss.hp>201?2:3):'WAVE 0'+Math.min(3,g.wave)+'　 •　'+g.enemies.length+' LEFT'}{boss&&<progress value={boss.hp} max={boss.max}/>}</center>
{g.intro>0&&<h1 className="intro">{['','The Fall of Lanka','The Palace Guard','Ravana'][g.wave]}<small>{g.wave===1?'Break through the gates':g.wave===2?'Clear the courtyard':'Defeat the king of Lanka'}</small></h1>}
<footer>{help}</footer>
<div className="pad">{control('w','▲')}{control('a','◀')}{control('s','▼')}{control('d','▶')}{control(' ','Jump')}{control('f','Lock')}</div>
<div className="actions">{control('1','Heal '+g.pots)}{control('shift','Dodge')}{control('q',g.special>0?Math.ceil(g.special)+'s':powers[h])}{control('r','Ult '+g.energy+'%')}{control('heavy','Heavy')}{control('light','Strike')}</div>
</>}
{(panel||g?.end)&&<div className="cover"><div className="card"><small>MAHAYUGA　 /　 LANKA</small><h2>{g?.end||panel}</h2>
{g?<>{g.end==='Victory'?<p>Ravana defeated · +150 gold · +5 crystals · +100 XP</p>:<p>{help}<br/>Leave red circles before impact. Strike within reach to charge your ultimate.</p>}
{g.end&&<button onClick={start}>Replay</button>}<button onClick={()=>{save();useGame.setState({game:null,page:''})}}>Return to lobby</button></>:
<>
{panel==='Character'&&heroes.map((name,i)=><button key={i} onClick={()=>{data.hero=i;update();page('')}}>{name} · {['Trishul','Chakra','Gada','Trishul'][i]} · {powers[i]}</button>)}
{panel==='Upgrades'&&<><p>Weapon rank {data.rank} · +{data.rank*12}% damage for all heroes</p><button disabled={data.gold<100} onClick={()=>{data.gold-=100;data.rank++;update()}}>Upgrade · 100 gold</button></>}
{panel==='Inventory'&&<p>{['Trishul','Sudarshan Chakra','Gada','Trishul'][h]} equipped · Rank {data.rank}<br/>{2+data.elixirs} healing potions per mission</p>}
{panel==='Store'&&<button disabled={data.gold<75} onClick={()=>{data.gold-=75;data.elixirs++;update()}}>Extra potion each mission · 75 gold</button>}
{panel==='Quests'&&<><p>Defeat 3 enemies · {data.kills} slain<br/>Lanka victories · {data.wins}</p><button disabled={data.claimed||data.kills<3} onClick={()=>{data.claimed=true;data.gold+=80;update()}}>{data.claimed?'Claimed':'Claim 80 gold'}</button></>}
{panel==='Settings'&&<><p>{help}</p><button onClick={()=>{data.sound=!data.sound;update();tone(550)}}>Sound {data.sound?'on':'off'}</button><button onClick={()=>{data.low=!data.low;update()}}>Graphics {data.low?'low':'high'}</button></>}
</>}
{!g?.end&&<button className="play" onClick={()=>page('')}>{g?'Resume':'Back'}</button>}</div></div>}
</>}
createRoot(document.getElementById('root')!).render(<App/>)


