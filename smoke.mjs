import {chromium} from 'playwright'
import {pathToFileURL} from 'node:url'
const browser=await chromium.launch({channel:'chrome',args:['--enable-unsafe-swiftshader']})
try{
let p=await browser.newPage({viewport:{width:960,height:540}})
p.on('pageerror',e=>console.log(e.message));p.on('console',m=>{if(m.type()==='error')console.log(m.text().slice(0,250))})
p.setDefaultTimeout(12000)
await p.goto(pathToFileURL(process.cwd()+'/dist/index.html').href)
let click=s=>p.getByRole('button',{name:s}).first().click()
await p.waitForTimeout(1800)
await p.screenshot({path:'../work/menu.jpg'})
await click('Character');await click('Durga ·');await click('Upgrades');await click('Upgrade ·');await click('Back');await p.reload();await click('PLAY')
await p.keyboard.down('w');await p.waitForTimeout(4000);await p.keyboard.up('w');await p.keyboard.press('q')
await p.screenshot({path:'../work/combat.jpg'});console.log(await p.locator('body').innerText())
await p.keyboard.press('Escape');await click('Return to lobby');console.log(await p.evaluate(()=>localStorage.mahayuga))
await p.setViewportSize({width:390,height:844})
await click('PLAY')
await p.waitForTimeout(3000)
await p.screenshot({path:'../work/mobile.jpg'})
await click('Dodge')
await click('Strike')
}finally{await browser.close()}

