# Purani Haveli (पुरानी हवेली) — 3D Horror Game for Android

**Godot 4.7.2** se bana ek **Granny-style 3D survival horror escape game** — real **CC0 `.glb` 3D models**, **scanned 1k PBR textures**, **studio horror audio**, **animated skeletal characters**, aur **Android touch controls** ke saath!

## Major Upgrades (v2.0)
- **Real CC0 `.glb` Models & Scanned PBR Textures:**
  - **Poly Haven CC0 1k PBR `.glb`:** Gothic Bed, Gothic Cabinet (Almari), Rocking Chair, Vintage Sofa, Arm Chair, Dining Table & Chairs, Gothic Coffee Table, Wooden Tables, Nightstand, Crowbar, Adjustable Wrench, Lanterns, Brass Diya Lantern, Chandeliers, Barrels, Barrel Stove Furnace, Military Crate, Haunted Picture Frames, Ornate Mirrors, Covered Vintage Car, Power Box (Fuse Box).
  - **Quaternius CC0 `.glb`:** Animated skeletal **Dadi** (`dadi.glb`), **Rohan** (`rohan.glb`), **Aarav** (`aarav.glb`), Kitchen Fridge/Oven/Sink/Cabinet, Bathtub/Toilet/Sink, Fireplace, Curtains, Bookshelves, Chest, Gas Can, Car/Torch Battery, Flare/Stun Gun, Key, Padlock, Locket, Bottle, Parchment Notes, Skulls, Bear Trap, Dead Trees, Bushes.
  - **Poly Haven 1k Scanned Surface Maps:** diffuse + normal + roughness (`wood_floor`, `dark_wooden_planks`, `damaged_plaster`, `blue_plaster_weathered`, `old_stone_wall`, `concrete_floor_damaged`, `dirty_carpet`, `green_metal_rust`, `brown_mud_leaves`).
- **Fixed Dadi Physics & Stair Navigation:**
  - `CharacterBody3D` real `move_and_slide()` + gravity + floor snap — Dadi **wall ya stair railing ke aar-paar bilkul nahi jaati!**
  - Doorway-centered, railing-safe multi-floor BFS graph (`Ground` ↔ `1st Floor` ↔ `Basement` ↔ `Backyard`) + dual-height wall raycast before direct chase + stuck recovery.
- **Skeletal Dadi Animations + Attack / Faint (Behos) / Bed Wakeup Sequence:**
  - Hunched creeping walk, chase run, glowing eyes, attached Poly Haven lantern & wooden club/cane!
  - Jab Dadi pakadti hai: overhead **attack swing animation** → Aarav ka camera **collapse/behos** hota hai → blackout **`RAAT X / 5`** card → **wahi Guest Room bed se eyelid double-blink ke saath wakeup**!
- **Upgraded Cutscenes & Atmosphere:** Cinema letterbox bars, smooth shot cross-fades, animated Dadi/Aarav/Rohan actors, exterior **storm rain particles**, floating foyer **dust motes**, lightning flashes, and sunrise reunion!
- **Studio Horror Audio:** Layered forest night wind + cabin rain ambience (indoor/outdoor muffled!), randomized wood/stone/grass footsteps, real door open/slam/locked/unlock SFX, drawers, whispers, Dadi groan/laugh/scream, player hurt/breath, car start/drive, magical ritual, and orchestral victory/loss endings.

## Game Features
- **3 Alag Endings:** Main Door Escape (4 locks + keypad), Backyard Vintage Car Escape (battery/petrol/wrench/key), aur True Ending *"Rohan Ka Sach"* (Basement Ritual Altar).
- **Android Touch Controls:** Floating joystick, swipe look, pick/open, use/hit, crouch, run, torch, decoy, drop, notes diary, keypad modal, 5-slot inventory.

## Kaise Khele / APK Download
1. GitHub par **Actions** tab kholo → latest **"Validate & Build Purani Haveli"** workflow par click karo → **Artifacts** se **`purani-haveli-android-apk`** download karo.
2. Zip extract karke **`purani_haveli.apk`** Android phone par install karo.

## Asset Credits & Licenses
- **3D Models & Textures (CC0 1.0):** [Poly Haven](https://polyhaven.com/) & [Quaternius](https://quaternius.com/) — see [`assets/models/CREDITS.md`](assets/models/CREDITS.md).
- **Studio Audio (CC BY 4.0):** *"Oculus Audio Pack 01" by Oculus VR, LLC (https://developers.meta.com/vr/downloads/package/oculus-audio-pack-1/), licensed under CC BY 4.0. Files renamed to the UCS naming convention; OGG previews transcoded from the original WAVs.* — see [`assets/audio/ATTRIBUTION.md`](assets/audio/ATTRIBUTION.md).
- Heartbeat & thunder WAVs generated procedurally via `tools/generate_assets.py`.