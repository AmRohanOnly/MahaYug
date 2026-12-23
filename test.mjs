import {Battle,fresh} from './battle.ts'
import assert from 'node:assert/strict'
for(let hero=0;hero<4;hero++){
let g=new Battle({...fresh,hero})
g.lock=true;g.keys.add('light')
for(let i=0;i<9000&&!g.end;i++){
let t=g.nearest(g.p)
if(t&&Math.hypot(t.x-g.p.x,t.z-g.p.z)>2.7)g.keys.add('w');else g.keys.delete('w')
if(g.p.hp<90)g.act('1')
g.act('r');g.act('q');g.tick(1/60)
}
console.log(hero,g.end,g.p.hp,g.time,g.save)
assert.equal(g.end,'Victory');assert.equal(g.save.gold,250);assert.equal(g.save.kills,6)}
let g=new Battle({...fresh})
for(let i=0;i<6000;i++)g.tick(1/60)
assert.equal(g.end,'Defeat')
