#!/usr/bin/env python3
"""
Fetch CC0 3D models (.glb packed from Poly Haven 1k glTF + Quaternius CC0 GLBs),
Poly Haven 1k PBR architectural textures, and Oculus Audio Pack 1 OGG studio SFX
for Purani Haveli (Godot 4.7.2, Android-optimized).
"""

import json
import os
import struct
import urllib.request

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
MODELS_PH = os.path.join(ROOT, "assets", "models", "ph")
MODELS_CHAR = os.path.join(ROOT, "assets", "models", "char")
MODELS_PROPS = os.path.join(ROOT, "assets", "models", "props")
TEX_PH = os.path.join(ROOT, "assets", "textures", "ph")
AUD_SFX = os.path.join(ROOT, "assets", "audio", "sfx")

for d in (MODELS_PH, MODELS_CHAR, MODELS_PROPS, TEX_PH, AUD_SFX):
    os.makedirs(d, exist_ok=True)

HEADERS = {"User-Agent": "Mozilla/5.0 (compatible; PuraniHaveliBuilder/1.0)"}


def fetch_bytes(url: str, timeout: int = 25) -> bytes:
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return r.read()


def fetch_json(url: str) -> dict:
    return json.loads(fetch_bytes(url).decode("utf-8"))


def save_file(path: str, data: bytes) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(data)


def pack_gltf_to_glb(gltf_json: dict, files_map: dict, out_path: str) -> int:
    """Packs a glTF 2.0 dict + relative-uri binary/image blobs into a single .glb."""
    bin_buf = bytearray()
    buffers = gltf_json.get("buffers", [])
    if not buffers:
        raise ValueError("No buffers in glTF")
    b0_uri = buffers[0].get("uri", "")
    if b0_uri not in files_map:
        raise ValueError(f"Missing buffer uri: {b0_uri}")
    bin_buf.extend(files_map[b0_uri])
    while len(bin_buf) % 4 != 0:
        bin_buf.append(0)
    buffers[0].pop("uri", None)

    buffer_views = gltf_json.setdefault("bufferViews", [])
    for img in gltf_json.get("images", []):
        uri = img.get("uri")
        if not uri:
            continue
        # Match uri strictly or by basename
        blob = files_map.get(uri)
        if blob is None:
            bn = os.path.basename(uri)
            for k, v in files_map.items():
                if os.path.basename(k) == bn:
                    blob = v
                    break
        if blob is None:
            raise ValueError(f"Missing image uri: {uri}")
        while len(bin_buf) % 4 != 0:
            bin_buf.append(0)
        offset = len(bin_buf)
        bin_buf.extend(blob)
        bv_idx = len(buffer_views)
        buffer_views.append({
            "buffer": 0,
            "byteOffset": offset,
            "byteLength": len(blob),
        })
        ext = os.path.splitext(uri)[1].lower()
        img["mimeType"] = "image/png" if ext == ".png" else "image/jpeg"
        img["bufferView"] = bv_idx
        img.pop("uri", None)

    while len(bin_buf) % 4 != 0:
        bin_buf.append(0)
    buffers[0]["byteLength"] = len(bin_buf)

    # Also remove any unsupported extensionsRequired only if unused? Keep as-is for Godot.
    json_bytes = json.dumps(gltf_json, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4 != 0:
        json_bytes += b" "

    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_buf)
    header = struct.pack("<4sII", b"glTF", 2, total_len)
    j_hdr = struct.pack("<II", len(json_bytes), 0x4E4F534A)
    b_hdr = struct.pack("<II", len(bin_buf), 0x004E4942)
    glb = header + j_hdr + json_bytes + b_hdr + bytes(bin_buf)
    save_file(out_path, glb)
    return len(glb)


def download_polyhaven_models():
    # Carefully selected realistic CC0 hero models (low/medium poly, Android-safe!)
    models = [
        ("GothicBed_01", "gothic_bed"),
        ("GothicCabinet_01", "gothic_cabinet"),
        ("Rockingchair_01", "rocking_chair"),
        ("Sofa_01", "old_sofa"),
        ("ArmChair_01", "arm_chair"),
        ("dining_table", "dining_table"),
        ("dining_chair_02", "dining_chair"),
        ("gothic_coffee_table", "coffee_table"),
        ("WoodenTable_01", "wooden_table"),
        ("ClassicNightstand_01", "nightstand"),
        ("crowbar_01", "crowbar"),
        ("adjustable_wrench", "wrench"),
        ("Lantern_01", "lantern"),
        ("brass_diya_lantern", "diya_lantern"),
        ("lantern_chandelier_01", "chandelier"),
        ("Barrel_01", "barrel"),
        ("barrel_stove", "barrel_stove"),
        ("old_military_crate", "military_crate"),
        ("fancy_picture_frame_01", "picture_frame"),
        ("ornate_mirror_01", "ornate_mirror"),
        ("covered_car", "covered_car"),
        ("power_box_01", "power_box"),
    ]
    print("=== Downloading & packing Poly Haven CC0 models (.glb) ===")
    for ph_id, out_name in models:
        out_path = os.path.join(MODELS_PH, f"{out_name}.glb")
        if os.path.exists(out_path) and os.path.getsize(out_path) > 10000:
            print(f"  [skip] {out_name}.glb ({os.path.getsize(out_path)//1024} KB)")
            continue
        try:
            meta = fetch_json(f"https://api.polyhaven.com/files/{ph_id}")
            g = meta["gltf"]["1k"]["gltf"]
            gltf_dict = fetch_json(g["url"])
            files_map = {}
            for rel_uri, info in g.get("include", {}).items():
                files_map[rel_uri] = fetch_bytes(info["url"], timeout=40)
            sz = pack_gltf_to_glb(gltf_dict, files_map, out_path)
            print(f"  [ok] {out_name}.glb ({sz/1024:.1f} KB)")
        except Exception as e:
            print(f"  [ERR] {ph_id} -> {out_name}: {e}")


def download_quaternius_glbs():
    base = "https://raw.githubusercontent.com/trebeljahr/quaternius-showcase/main/public/glb"
    chars = [
        ("modular_women/Witch.glb", "dadi.glb"),
        ("modular_men/Casual.glb", "rohan.glb"),
        ("modular_men/Casual2.glb", "aarav.glb"),
    ]
    props = [
        ("house_interior_pack/Bathroom_Bathtub.glb", "bathtub.glb"),
        ("house_interior_pack/Bathroom_Sink.glb", "bath_sink.glb"),
        ("house_interior_pack/Bathroom_Toilet.glb", "toilet.glb"),
        ("house_interior_pack/Kitchen_Fridge.glb", "fridge.glb"),
        ("house_interior_pack/Kitchen_Oven_Large.glb", "oven.glb"),
        ("house_interior_pack/Kitchen_Sink.glb", "kitchen_sink.glb"),
        ("house_interior_pack/Kitchen_Cabinet1.glb", "kitchen_cabinet.glb"),
        ("house_interior_pack/Fireplace.glb", "fireplace.glb"),
        ("house_interior_pack/Curtains_Double.glb", "curtains.glb"),
        ("house_interior_pack/Bookshelf.glb", "bookshelf.glb"),
        ("house_interior_pack/Drawer_1.glb", "drawer.glb"),
        ("house_interior_pack/Houseplant_2.glb", "plant.glb"),
        ("house_interior_pack/Carpet_1.glb", "rug.glb"),
        ("survival_pack/GasCan.glb", "gas_can.glb"),
        ("survival_pack/Battery_Big.glb", "car_battery.glb"),
        ("survival_pack/Battery_Small.glb", "torch_battery.glb"),
        ("survival_pack/FlareGun.glb", "stun_gun.glb"),
        ("survival_pack/BearTrap_Open.glb", "bear_trap.glb"),
        ("rpg_items_pack/Key1.glb", "key_gold.glb"),
        ("rpg_items_pack/Padlock.glb", "padlock.glb"),
        ("rpg_items_pack/Necklace1.glb", "locket.glb"),
        ("rpg_items_pack/Potion1_Empty.glb", "bottle.glb"),
        ("rpg_items_pack/Parchment.glb", "parchment.glb"),
        ("rpg_items_pack/Skull.glb", "skull.glb"),
        ("rpg_items_pack/Chest_Closed.glb", "chest.glb"),
        ("rpg_items_pack/Dart.glb", "dart.glb"),
        ("nature_pack/BirchTree_Dead_1.glb", "dead_tree_1.glb"),
        ("nature_pack/BirchTree_Dead_2.glb", "dead_tree_2.glb"),
        ("nature_pack/Bush_1.glb", "bush.glb"),
    ]
    print("=== Downloading Quaternius CC0 character GLBs ===")
    for src, dst in chars:
        p = os.path.join(MODELS_CHAR, dst)
        if os.path.exists(p) and os.path.getsize(p) > 10000:
            print(f"  [skip] {dst}")
            continue
        try:
            data = fetch_bytes(f"{base}/{src}", timeout=30)
            save_file(p, data)
            print(f"  [ok] char/{dst} ({len(data)/1024:.1f} KB)")
        except Exception as e:
            print(f"  [ERR] {src}: {e}")

    print("=== Downloading Quaternius CC0 interior/prop GLBs ===")
    for src, dst in props:
        p = os.path.join(MODELS_PROPS, dst)
        if os.path.exists(p) and os.path.getsize(p) > 2000:
            print(f"  [skip] {dst}")
            continue
        try:
            data = fetch_bytes(f"{base}/{src}", timeout=30)
            save_file(p, data)
            print(f"  [ok] props/{dst} ({len(data)/1024:.1f} KB)")
        except Exception as e:
            print(f"  [ERR] {src}: {e}")


def download_polyhaven_textures():
    textures = [
        ("old_wood_floor", "ph_wood_floor"),
        ("dark_wooden_planks", "ph_wood_dark"),
        ("damaged_plaster", "ph_plaster_damaged"),
        ("blue_plaster_weathered", "ph_plaster_blue"),
        ("old_stone_wall", "ph_stone_wall"),
        ("concrete_floor_damaged_01", "ph_concrete"),
        ("dirty_carpet", "ph_carpet"),
        ("green_metal_rust", "ph_metal_rust"),
        ("brown_mud_leaves_01", "ph_yard_mud"),
    ]
    print("=== Downloading Poly Haven CC0 1k PBR textures ===")
    for ph_id, out_name in textures:
        try:
            meta = fetch_json(f"https://api.polyhaven.com/files/{ph_id}")
            for slot, suffix in [("Diffuse", "diff"), ("nor_gl", "nor"), ("Rough", "rough")]:
                p = os.path.join(TEX_PH, f"{out_name}_{suffix}.jpg")
                if os.path.exists(p) and os.path.getsize(p) > 10000:
                    continue
                if slot in meta and "1k" in meta[slot] and "jpg" in meta[slot]["1k"]:
                    url = meta[slot]["1k"]["jpg"]["url"]
                    data = fetch_bytes(url, timeout=30)
                    save_file(p, data)
                    print(f"  [ok] {out_name}_{suffix}.jpg ({len(data)/1024:.0f} KB)")
        except Exception as e:
            print(f"  [ERR] {ph_id}: {e}")


def download_oculus_audio():
    base = "https://raw.githubusercontent.com/facebookincubator/Meta-open-sound/main/corpora/oculus-audio-pack/ogg"
    sounds = [
        ("AMBForst_Night_LOOP_01.ogg", "amb_night.ogg"),
        ("RAINInt_ForestCabinRain_LOOP_01.ogg", "amb_rain.ogg"),
        ("AMBHome_RoomTone_LOOP_01.ogg", "amb_room.ogg"),
        ("DSGNDron_DroneCreepy_OS_01.ogg", "drone_creepy_1.ogg"),
        ("DSGNDron_DroneCreepy_OS_02.ogg", "drone_creepy_2.ogg"),
        ("DSGNImpt_ImpactCreepyReverb_OS_01.ogg", "impact_creepy.ogg"),
        ("MUSCStr_StringsCreepy_OS_01.ogg", "strings_creepy.ogg"),
        ("MUSCKeyd_PipeOrganCreepy_OS_01.ogg", "organ_creepy.ogg"),
        ("WOODFric_CreaksCreepyReverb_OS_01.ogg", "wood_creak_1.ogg"),
        ("WOODFric_CreaksCreepyReverb_OS_02.ogg", "wood_creak_2.ogg"),
        ("CHAINMvmt_ChainsCreepy_OS_01.ogg", "chains_creepy.ogg"),
        ("CLOCKTick_ClockCreepyReverb_OS_01.ogg", "clock_creepy.ogg"),
        ("VOXWhsp_WhispersCreepyReverb_OS_01.ogg", "whisper_reverb.ogg"),
        ("VOXFem_GroanCreepy_OS_01.ogg", "dadi_groan.ogg"),
        ("VOXLaff_EvilLaugh_OS_01.ogg", "dadi_laugh.ogg"),
        ("VOXScrm_FemaleScream_OS_01.ogg", "dadi_scream.ogg"),
        ("VOXMale_Male01Hurt_OS_01.ogg", "player_hurt.ogg"),
        ("HMNBrth_MaleBreathing_OS_01.ogg", "player_breath.ogg"),
        ("FEETHmn_ShoeWoodWalk_OS_01.ogg", "step_wood_1.ogg"),
        ("FEETHmn_ShoeWoodWalk_OS_02.ogg", "step_wood_2.ogg"),
        ("FEETHmn_ShoeWoodWalk_OS_03.ogg", "step_wood_3.ogg"),
        ("FEETHmn_ShoeWoodRun_OS_01.ogg", "run_wood_1.ogg"),
        ("FEETHmn_ShoeWoodRun_OS_02.ogg", "run_wood_2.ogg"),
        ("FEETHmn_ShoeConcreteWalk_OS_01.ogg", "step_stone_1.ogg"),
        ("FEETHmn_ShoeConcreteWalk_OS_02.ogg", "step_stone_2.ogg"),
        ("FEETHmn_ShoeGrassWalk_OS_01.ogg", "step_grass_1.ogg"),
        ("DOORWood_FrontDoorOpen_OS_01.ogg", "door_open.ogg"),
        ("DOORWood_FrontDoorClose_OS_01.ogg", "door_slam.ogg"),
        ("DOORHdwr_FrontDoorKnob_OS_01.ogg", "door_locked.ogg"),
        ("DRWRWood_DrawerOpen_OS_01.ogg", "drawer_open.ogg"),
        ("DRWRWood_DrawerClose_OS_01.ogg", "drawer_close.ogg"),
        ("MECHLock_DoorUnlockKey_OS_01.ogg", "unlock.ogg"),
        ("MECHSwtch_SwitchSmallOn_OS_01.ogg", "click.ogg"),
        ("GLASBrk_GlassBottleBreak_OS_01.ogg", "glass_break.ogg"),
        ("FGHTImpt_PunchHardest_OS_01.ogg", "hit_hard.ogg"),
        ("METLImpt_MetalHitSurface_OS_01.ogg", "metal_hit.ogg"),
        ("OBJKey_KeyDrop_OS_01.ogg", "key_pickup.ogg"),
        ("PAPRHndl_BookPageTurns_OS_01.ogg", "note_pickup.ogg"),
        ("SWSH_Swoosh_OS_01.ogg", "swoosh.ogg"),
        ("VEHCar_CarStartRunStop_OS_01.ogg", "car_start.ogg"),
        ("VEHCar_CarEngineHigh_LOOP_01.ogg", "car_drive.ogg"),
        ("MUSCStngr_VictoryOrchestral_OS_01.ogg", "ending_victory.ogg"),
        ("MUSCStngr_LossOrchestral_OS_01.ogg", "ending_loss.ogg"),
        ("MAGSpel_MagicSpell_OS_01.ogg", "ritual_magic.ogg"),
    ]
    print("=== Downloading Oculus Audio Pack 1 OGG studio SFX ===")
    for src, dst in sounds:
        p = os.path.join(AUD_SFX, dst)
        if os.path.exists(p) and os.path.getsize(p) > 500:
            continue
        try:
            data = fetch_bytes(f"{base}/{src}", timeout=25)
            save_file(p, data)
            print(f"  [ok] sfx/{dst} ({len(data)/1024:.1f} KB)")
        except Exception as e:
            print(f"  [ERR] {src}: {e}")


if __name__ == "__main__":
    download_quaternius_glbs()
    download_polyhaven_models()
    download_polyhaven_textures()
    download_oculus_audio()
    print("=== DONE ===")
