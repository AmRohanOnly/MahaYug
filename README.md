# Mahayuga · Gods vs Ravana

The current project is in MahayugaNative. Open project.godot with Godot 4.8. Shiva is editable in source/Shiva.blend using Blender 4.5. The Windows and Android presets use standard installed export templates and local signing settings.

## Native campaign preview 0.2

Pick a portrait, then Play. The Missions panel selects unlocked encounters. Clear each encounter to unlock the next. The four battles share a 3D courtyard and progress through guards, archers, a gatekeeper and three phases of Ravana. Rain of Fire adds meteors, The Last Sanctuary requires holding the gold circle each wave, and The Ten Crowns removes companions. XP, currency, hero ranks, potion stock, wins and unlocked missions persist locally. Replays start at wave one. Use the same installation to retain progress.

Move with WASD or the left stick. Hold Shift or push the stick fully to sprint. Drag to aim, L to toggle automatic targeting, J or click for a three-hit chain, Q for the hero skill, R for a charged ultimate, Space to dodge, F to jump and H to heal. Escape pauses. Avoid the red rings as they resolve. All combat actions have touch controls.

The characters share a rig. Their weapons, colors, accessories, stats and skills vary. The supplied lobby illustration provides portraits, title and mission art. Native models, motion and scenery are early work. Offline single-player only. The APK is debug signed for arm64. Mobile play and sustained performance need device testing.

Run Godot with --headless --path MahayugaNative --quit-after 450 -- --verify and check for VERIFY_OK and no script errors. The test simulates combat, including automated positioning and timed jumps, and uses a separate test save. Run with --path MahayugaNative -- --smoke to capture the lobby, combat and boss in the Godot user directory.

The root browser project and previews document an earlier prototype. They do not represent the native build.

## Sources

The native project uses the [MakeHuman base and targets](https://github.com/makehumancommunity/makehuman) under CC0 and [Poly Haven Stone Floor](https://polyhaven.com/a/stone_floor) under CC0. Sky artwork was generated for this project. The browser prototype includes supplied reference images. [Godot license](https://godotengine.org/license/).

## Browser prototype
# Mahayuga • Gods vs Ravana

Open dist/index.html in a WebGL 2 browser. The bundle runs offline. Keep the same browser and file location for local saves. Browser storage restrictions can prevent saving on file URLs. Use npm run dev for a consistent localhost origin.

## The Fall of Lanka

Choose a hero, press Play and defeat two groups of guards and Ravana. Your companion fights independently. Press F to face the nearest opponent, advance with W and hold left mouse to chain strikes. Move outside red circles or dodge just before impact. Hits fill the ultimate gauge. Healing potions refill each mission. Use gold in Upgrades or Store. Claim a quest bonus after three kills.

Use WASD to move, drag to rotate the unlocked camera, right mouse for heavy attack, Shift to evade, Space to jump, Q for a hero skill, R for ultimate, 1 to heal and Escape to pause. On touch displays hold the direction and attack buttons. Landscape gives a wider field of view.

## Development

Use Node 24 or newer. Run npm ci, npm run check, npm test and npm run build. For a local Chrome smoke test, create a sibling work directory and run node smoke.mjs. The smoke test writes screenshots there.

battle.ts owns simulation, world.tsx builds procedural meshes and animates combat, main.tsx handles controls, audio, saves and UI. Vite packages a standalone HTML file.

## Scope

Single-player vertical slice with one arena. Character skills and stats vary, with shared movement and some shared attack animations. Combat uses distance and timed area checks. The account level and weapon upgrades apply to all heroes. Crystals are collected only. No backend, online play, additional campaign maps, equipment loot system, voiced scenes or orchestral score. The lobby combines generated hero illustrations and sky art with a procedural platform. View 3D model shows the gameplay mesh. The logo, portraits and ability icons use the supplied screenshot artwork through CSS. The source contains both references. Confirm rights before distributing these assets. Physical mobile devices and sustained performance on low-end hardware remain untested.


