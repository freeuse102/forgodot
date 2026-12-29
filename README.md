# Purani Haveli (पुरानी हवेली) — 3D Horror Game for Android

**Godot 4.7.2** se bana ek **Granny-style 3D survival horror escape game** — khaas **Android phones** aur **Hindi/Hinglish story** ke saath!

## Game Features
- **Bada Purana Wooden Ghar:**
  - **Ground Floor:** Grand Foyer (Main Exit Door + 4 locks + Royal Carpet), Living Room (Fireplace & Almari), Dining Room, Kitchen (checkered tiles), Back Hall / Mudroom.
  - **First Floor:** Guest Bedroom (Player Spawn), Study / Library, Master Bedroom (Dadi's Room + Locked Safe), Old Bathroom, Balcony landing overlooking Foyer.
  - **Basement:** Boiler / Furnace Room (Fuse Box), Cold Storage Cellar, aur gupt **Secret Ritual Chamber** (jahan **Rohan** band hai!).
  - **Backyard:** Misty fenced compound, **Tool Shed**, **Old Stone Well**, aur **Vintage Car** escape gate!
- **Hiding System:** Bed ke neeche, Almari (wardrobe), aur Basement Crate mein chhupo (agar Dadi ne ghuste dekh liya toh khatra!).
- **Weapons & Stealth Tools:** Crowbar (Sariya — planks todo + Dadi ko stun karo), Pavitra Stun Gun (door se behosh karo), Khaali Bottle (Decoy phenko), Flashlight (battery ke saath).
- **Enemy AI ("Dadi"):** Multi-floor pathfinding (Ground ↔ 1st Floor ↔ Basement ↔ Backyard), awaaz sun kar investigate, chase, search, aur stun states!
- **Hindi/Hinglish Story & Cutscenes:** Starting cutscene, Night 1–5 wakeup lines, 5 collectible story notes, Game Over, aur **3 alag Endings**:
  1. **Ending 1 — Bhaag Niklo (Main Door Escape):** 4 locks khol kar (Crowbar, Bolt Cutters, Padlock Key, Basement Fuse + Keypad Code) bhaago!
  2. **Ending 2 — Aakhiri Safar (Backyard Car Escape):** Car Battery + Petrol Can + Wrench + Car Key laga kar gate tod do!
  3. **Ending 3 — True Ending ("Rohan Ka Sach"):** Secret Basement Ritual Altar par *Rohan Ka Locket* + *Purana Diya* rakh kar Dadi ka shraap todo aur Rohan ko zinda bachao!
- **Full Android Touch Controls:** Floating Virtual Joystick, Right-side Swipe Camera, Pick/Open, Use/Hit, Crouch, Run, Torch, Decoy, Drop, Inventory Hotbar, Notes Diary, aur Keypad Modal!
- **Procedural PBR Textures & Horror Audio:** 16 seamless texture pairs (albedo + normal maps) aur 16 horror WAV sound effects/ambience repo mein included hain.

## Kaise Khele / APK Kaise Milega?

### Option 1: GitHub se Direct Android APK Download (Sabse Aasan!)
Is repo mein `.github/workflows/build_android.yml` configured hai:
1. GitHub par **Actions** tab kholo.
2. Latest **"Validate & Build Purani Haveli"** workflow run par click karo.
3. Neeche **Artifacts** section se **`purani-haveli-android-apk`** download karo aur unzip karke apne Android phone mein install karo!

### Option 2: Khud Godot 4.7.2 Mein Open Karein (PC par)
1. [Godot Engine 4.7.2](https://godotengine.org/download) download karo (standard version).
2. Is repo ko clone/download karke **`project.godot`** ko Godot mein Import karo.
3. Play dabao (PC controls: `WASD` move, `Shift` run, `C` crouch, `E` interact, `F` use/attack, `L` torch, `G` drop) ya `Project -> Export -> Android` se APK banao.

## Assets Regenerate Karna
Agar textures ya sound effects dobara generate karne hon:
```bash
python3 tools/generate_assets.py
```

*(Note: Aap baad mein aur photo-realistic feel ke liye Poly Haven textures ya Mixamo/Sketchfab `.glb` 3D models bhi drop-in replace kar sakte hain.)*