#!/usr/bin/env python3
"""
Generate seamless procedural PBR textures (albedo + normal/roughness) and
atmospheric horror WAV audio assets for Purani Haveli (Godot 4.7, Android).
Uses only Python stdlib so it runs anywhere with zero external deps.
"""

import math
import os
import random
import struct
import wave
import zlib

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
TEX_DIR = os.path.join(ROOT, "assets", "textures")
AUD_DIR = os.path.join(ROOT, "assets", "audio")
os.makedirs(TEX_DIR, exist_ok=True)
os.makedirs(AUD_DIR, exist_ok=True)


def clamp(v, lo=0.0, hi=1.0):
    return lo if v < lo else (hi if v > hi else v)


def hash2d(ix, iy, seed=0):
    n = (ix * 374761393 + iy * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFFFF) / float(0xFFFFFF)


def smoothstep(t):
    return t * t * (3.0 - 2.0 * t)


def tile_value_noise(x, y, period, seed=0):
    fx = x * period
    fy = y * period
    ix = int(math.floor(fx)) % period
    iy = int(math.floor(fy)) % period
    ix1 = (ix + 1) % period
    iy1 = (iy + 1) % period
    tx = smoothstep(fx - math.floor(fx))
    ty = smoothstep(fy - math.floor(fy))
    v00 = hash2d(ix, iy, seed)
    v10 = hash2d(ix1, iy, seed)
    v01 = hash2d(ix, iy1, seed)
    v11 = hash2d(ix1, iy1, seed)
    vx0 = v00 + (v10 - v00) * tx
    vx1 = v01 + (v11 - v01) * tx
    return vx0 + (vx1 - vx0) * ty


def fbm(x, y, base_period=8, octaves=4, seed=0):
    total = 0.0
    amp = 0.5
    norm = 0.0
    period = base_period
    for i in range(octaves):
        total += tile_value_noise(x, y, period, seed + i * 31) * amp
        norm += amp
        amp *= 0.5
        period *= 2
    return total / norm


def write_png(path, width, height, rows_bytes, color_type=2):
    def chunk(ctype, data):
        c = ctype + data
        return struct.pack(">I", len(data)) + c + struct.pack(">I", zlib.crc32(c) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", width, height, 8, color_type, 0, 0, 0)
    raw = b"".join(b"\x00" + r for r in rows_bytes)
    idat = zlib.compress(raw, level=6)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


def save_rgb_height_pair(name, size, pixel_fn, normal_strength=3.0):
    """Generates <name>.png (albedo RGB) and <name>_normal.png (tangent normal map)."""
    albedo_rows = []
    heights = [[0.0] * size for _ in range(size)]
    for y in range(size):
        v = y / float(size)
        row = bytearray(size * 3)
        for x in range(size):
            u = x / float(size)
            r, g, b, h = pixel_fn(u, v)
            row[x * 3] = int(clamp(r) * 255)
            row[x * 3 + 1] = int(clamp(g) * 255)
            row[x * 3 + 2] = int(clamp(b) * 255)
            heights[y][x] = h
        albedo_rows.append(bytes(row))
    write_png(os.path.join(TEX_DIR, f"{name}.png"), size, size, albedo_rows, color_type=2)

    if normal_strength > 0.0:
        n_rows = []
        for y in range(size):
            row = bytearray(size * 3)
            ym = (y - 1) % size
            yp = (y + 1) % size
            for x in range(size):
                xm = (x - 1) % size
                xp = (x + 1) % size
                dx = (heights[y][xp] - heights[y][xm]) * normal_strength
                dy = (heights[yp][x] - heights[ym][x]) * normal_strength
                nx, ny, nz = -dx, -dy, 1.0
                inv_len = 1.0 / math.sqrt(nx * nx + ny * ny + nz * nz)
                row[x * 3] = int(clamp(nx * inv_len * 0.5 + 0.5) * 255)
                row[x * 3 + 1] = int(clamp(ny * inv_len * 0.5 + 0.5) * 255)
                row[x * 3 + 2] = int(clamp(nz * inv_len * 0.5 + 0.5) * 255)
            n_rows.append(bytes(row))
        write_png(os.path.join(TEX_DIR, f"{name}_normal.png"), size, size, n_rows, color_type=2)


def wood_planks(base_rgb, plank_count=6, seed=1, weathered=0.22):
    def fn(u, v):
        pv = v * plank_count
        pidx = int(math.floor(pv))
        py = pv - pidx
        seam_y = 1.0 - min(py, 1.0 - py) * 18.0
        seam_y = clamp(seam_y)
        joint_u = (u + (pidx * 0.37)) % 1.0
        seam_x = clamp(1.0 - min(joint_u, 1.0 - joint_u) * 65.0)
        seam = max(seam_y, seam_x)
        tone = (hash2d(pidx, 7, seed) - 0.5) * 0.16
        grain_n = fbm(u * 2.0, v * 12.0 + pidx * 0.31, base_period=4, octaves=4, seed=seed)
        ring = math.sin((py * 10.0 + grain_n * 5.2) * math.pi) * 0.5 + 0.5
        grime = fbm(u, v, base_period=4, octaves=3, seed=seed + 99)
        dark = 1.0 - seam * 0.65 - max(0.0, grime - 0.55) * weathered * 1.4
        r = (base_rgb[0] + tone) * (0.72 + 0.34 * ring) * dark
        g = (base_rgb[1] + tone * 0.8) * (0.72 + 0.32 * ring) * dark
        b = (base_rgb[2] + tone * 0.6) * (0.72 + 0.30 * ring) * dark
        # Nail dots near joints
        nail = 0.0
        if abs(joint_u - 0.035) < 0.014 or abs(joint_u - 0.965) < 0.014:
            if abs(py - 0.22) < 0.055 or abs(py - 0.78) < 0.055:
                nail = 1.0
                r *= 0.35
                g *= 0.35
                b *= 0.38
        h = (0.65 + ring * 0.25 - seam * 0.6 - nail * 0.2)
        return r, g, b, h
    return fn


def wallpaper(base_rgb, stripe_rgb, seed=10):
    def fn(u, v):
        stripe = 0.5 + 0.5 * math.cos(u * math.pi * 16.0)
        stripe = stripe ** 2.4
        motif = math.sin(u * math.pi * 16.0) * math.sin(v * math.pi * 12.0)
        motif = clamp(motif * 0.5 + 0.5)
        peel = fbm(u, v, base_period=4, octaves=4, seed=seed)
        stain = clamp((fbm(u, v * 0.5, base_period=4, octaves=3, seed=seed + 41) - 0.48) * 2.2)
        # Water damage stronger near top/bottom
        damp = clamp(1.0 - min(v, 1.0 - v) * 3.8) * stain
        mix_f = stripe * 0.45 + motif * 0.14
        r = base_rgb[0] * (1.0 - mix_f) + stripe_rgb[0] * mix_f
        g = base_rgb[1] * (1.0 - mix_f) + stripe_rgb[1] * mix_f
        b = base_rgb[2] * (1.0 - mix_f) + stripe_rgb[2] * mix_f
        # Peel patch reveals plaster
        if peel > 0.74:
            pf = clamp((peel - 0.74) * 8.0)
            r = r * (1 - pf) + 0.32 * pf
            g = g * (1 - pf) + 0.28 * pf
            b = b * (1 - pf) + 0.24 * pf
        r *= (1.0 - damp * 0.45 - stain * 0.15)
        g *= (1.0 - damp * 0.48 - stain * 0.18)
        b *= (1.0 - damp * 0.52 - stain * 0.20)
        h = 0.55 + mix_f * 0.12 - (0.3 if peel > 0.74 else 0.0) - stain * 0.1
        return r, g, b, h
    return fn


def stone_bricks(base_rgb, rows=6, cols=4, seed=22):
    def fn(u, v):
        rv = v * rows
        ridx = int(math.floor(rv))
        ry = rv - ridx
        cu = (u + (0.5 if ridx % 2 else 0.0)) * cols
        cidx = int(math.floor(cu))
        cx = cu - cidx
        mortar_y = clamp(1.0 - min(ry, 1.0 - ry) * 14.0)
        mortar_x = clamp(1.0 - min(cx, 1.0 - cx) * 14.0)
        mortar = max(mortar_x, mortar_y)
        n = fbm(u, v, base_period=8, octaves=4, seed=seed)
        moss = clamp((fbm(u, v, base_period=4, octaves=3, seed=seed + 77) - 0.62) * 3.0)
        btone = (hash2d(cidx % cols, ridx % rows, seed) - 0.5) * 0.18
        r = (base_rgb[0] + btone) * (0.7 + 0.55 * n)
        g = (base_rgb[1] + btone) * (0.7 + 0.55 * n)
        b = (base_rgb[2] + btone) * (0.7 + 0.55 * n)
        if mortar > 0.05:
            r = r * (1 - mortar) + 0.11 * mortar
            g = g * (1 - mortar) + 0.11 * mortar
            b = b * (1 - mortar) + 0.10 * mortar
        if moss > 0.0:
            r = r * (1 - moss * 0.55) + 0.08 * moss
            g = g * (1 - moss * 0.35) + 0.18 * moss
            b = b * (1 - moss * 0.65) + 0.06 * moss
        h = (0.72 + n * 0.28) * (1.0 - mortar * 0.72)
        return r, g, b, h
    return fn


def checkered_tile(col_a, col_b, tiles=4, seed=33):
    def fn(u, v):
        tu = u * tiles
        tv = v * tiles
        ix = int(math.floor(tu))
        iy = int(math.floor(tv))
        fx = tu - ix
        fy = tv - iy
        grout = max(clamp(1.0 - min(fx, 1.0 - fx) * 26.0), clamp(1.0 - min(fy, 1.0 - fy) * 26.0))
        base = col_a if (ix + iy) % 2 == 0 else col_b
        grime = fbm(u, v, base_period=8, octaves=4, seed=seed)
        crack = abs(fbm(u * 2.0, v * 2.0, base_period=4, octaves=3, seed=seed + 19) - 0.5)
        crack_f = clamp(1.0 - crack * 55.0) * (1.0 if grime > 0.52 else 0.0)
        dark = 1.0 - grout * 0.65 - crack_f * 0.45 - max(0.0, grime - 0.45) * 0.45
        r = base[0] * dark
        g = base[1] * dark
        b = base[2] * dark
        h = 0.75 - grout * 0.55 - crack_f * 0.35
        return r, g, b, h
    return fn


def carpet_runner(base_rgb, gold_rgb, seed=44):
    def fn(u, v):
        weave = math.sin(u * math.pi * 80.0) * math.sin(v * math.pi * 80.0) * 0.06
        border = 1.0 if (u < 0.1 or u > 0.9 or abs(u - 0.14) < 0.02 or abs(u - 0.86) < 0.02) else 0.0
        diamond = abs(((u * 4.0) % 1.0) - 0.5) + abs(((v * 8.0) % 1.0) - 0.5)
        pat = 1.0 if (0.36 < diamond < 0.45) else 0.0
        wear = fbm(u, v, base_period=4, octaves=3, seed=seed)
        mix = max(border * 0.85, pat * 0.7)
        r = (base_rgb[0] * (1 - mix) + gold_rgb[0] * mix + weave) * (0.72 + wear * 0.4)
        g = (base_rgb[1] * (1 - mix) + gold_rgb[1] * mix + weave) * (0.72 + wear * 0.4)
        b = (base_rgb[2] * (1 - mix) + gold_rgb[2] * mix + weave) * (0.72 + wear * 0.4)
        h = 0.5 + weave * 3.0 + mix * 0.15
        return r, g, b, h
    return fn


def mud_grass(seed=55):
    def fn(u, v):
        n = fbm(u, v, base_period=8, octaves=4, seed=seed)
        blade = fbm(u * 2.0, v * 2.0, base_period=16, octaves=3, seed=seed + 13)
        grass_m = clamp((n - 0.44) * 3.2)
        mr, mg, mb = 0.16, 0.12, 0.08
        gr, gg, gb = 0.10, 0.19, 0.08
        r = mr * (1 - grass_m) + gr * grass_m + (blade - 0.5) * 0.06
        g = mg * (1 - grass_m) + gg * grass_m + (blade - 0.5) * 0.09
        b = mb * (1 - grass_m) + gb * grass_m + (blade - 0.5) * 0.05
        h = 0.35 + n * 0.3 + blade * 0.35
        return r, g, b, h
    return fn


def rusted_metal(seed=66):
    def fn(u, v):
        n = fbm(u, v, base_period=8, octaves=4, seed=seed)
        rust = clamp((fbm(u, v, base_period=6, octaves=4, seed=seed + 29) - 0.45) * 2.8)
        base = 0.23 + n * 0.14
        r = base * (1 - rust) + (0.38 + n * 0.14) * rust
        g = base * (1 - rust) + (0.16 + n * 0.06) * rust
        b = (base * 1.08) * (1 - rust) + (0.08 + n * 0.03) * rust
        h = 0.65 - rust * 0.32 + n * 0.15
        return r, g, b, h
    return fn


def plaster_ceiling(seed=77):
    def fn(u, v):
        n = fbm(u, v, base_period=6, octaves=4, seed=seed)
        damp = clamp((fbm(u, v, base_period=4, octaves=3, seed=seed + 17) - 0.55) * 2.5)
        r = (0.40 + n * 0.14) * (1 - damp * 0.4)
        g = (0.37 + n * 0.13) * (1 - damp * 0.45)
        b = (0.33 + n * 0.11) * (1 - damp * 0.5)
        return r, g, b, 0.5 + n * 0.2 - damp * 0.15
    return fn


def generate_textures():
    print("Generating seamless PBR textures...")
    size = 256
    save_rgb_height_pair("wood_floor_dark", size, wood_planks((0.28, 0.17, 0.10), 6, seed=1, weathered=0.35), 3.8)
    save_rgb_height_pair("wood_floor_warm", size, wood_planks((0.38, 0.24, 0.13), 6, seed=2, weathered=0.22), 3.5)
    save_rgb_height_pair("wood_wall_old", size, wood_planks((0.24, 0.15, 0.09), 8, seed=3, weathered=0.38), 4.0)
    save_rgb_height_pair("wood_door", size, wood_planks((0.29, 0.16, 0.09), 4, seed=4, weathered=0.3), 4.2)
    save_rgb_height_pair("wallpaper_dining", size, wallpaper((0.30, 0.11, 0.11), (0.43, 0.22, 0.16), seed=11), 2.0)
    save_rgb_height_pair("wallpaper_guest", size, wallpaper((0.18, 0.26, 0.25), (0.31, 0.38, 0.31), seed=12), 2.0)
    save_rgb_height_pair("wallpaper_master", size, wallpaper((0.22, 0.08, 0.12), (0.34, 0.15, 0.17), seed=13), 2.2)
    save_rgb_height_pair("wallpaper_kitchen", size, wallpaper((0.27, 0.31, 0.22), (0.38, 0.40, 0.28), seed=14), 2.0)
    save_rgb_height_pair("stone_basement", size, stone_bricks((0.26, 0.25, 0.24), 6, 4, seed=21), 5.0)
    save_rgb_height_pair("tile_kitchen", size, checkered_tile((0.56, 0.52, 0.44), (0.14, 0.14, 0.13), 4, seed=31), 3.2)
    save_rgb_height_pair("tile_bathroom", size, checkered_tile((0.39, 0.48, 0.45), (0.28, 0.36, 0.34), 6, seed=32), 3.0)
    save_rgb_height_pair("carpet_royal", size, carpet_runner((0.40, 0.08, 0.08), (0.64, 0.46, 0.18), seed=41), 1.8)
    save_rgb_height_pair("yard_ground", size, mud_grass(seed=51), 4.0)
    save_rgb_height_pair("rusted_metal", size, rusted_metal(seed=61), 3.8)
    save_rgb_height_pair("plaster_old", size, plaster_ceiling(seed=71), 2.2)
    save_rgb_height_pair("concrete_floor", size, stone_bricks((0.22, 0.22, 0.23), 2, 2, seed=81), 2.8)
    print("Textures done!")


def write_wav(path, samples, sample_rate=22050):
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)
        data = struct.pack(f"<{len(samples)}h", *[int(clamp(s, -1.0, 1.0) * 32000) for s in samples])
        wf.writeframes(data)


def generate_audio():
    print("Generating procedural horror WAV audio...")
    sr = 22050
    rng = random.Random(42)

    # 1. Horror ambient wind + creak drone (8s loop)
    dur = 8.0
    n = int(sr * dur)
    lp = 0.0
    amb = []
    for i in range(n):
        t = i / sr
        wn = rng.uniform(-1.0, 1.0)
        lp = lp * 0.985 + wn * 0.015
        mod = 0.65 + 0.35 * math.sin(2.0 * math.pi * t / dur)
        drone = 0.18 * math.sin(2.0 * math.pi * 55.0 * t) + 0.12 * math.sin(2.0 * math.pi * 58.5 * t)
        sub = 0.14 * math.sin(2.0 * math.pi * 36.0 * t) * (0.6 + 0.4 * math.sin(2.0 * math.pi * t * 0.25))
        amb.append((lp * 3.8 * mod + drone + sub) * 0.45)
    write_wav(os.path.join(AUD_DIR, "ambience_haveli.wav"), amb, sr)

    # 2. Chase tension drone (4s loop)
    dur = 4.0
    n = int(sr * dur)
    chase = []
    for i in range(n):
        t = i / sr
        pulse = 0.55 + 0.45 * math.sin(2.0 * math.pi * 2.5 * t)
        s1 = math.sin(2.0 * math.pi * (92.0 + 4.0 * math.sin(t * 7.0)) * t)
        s2 = math.sin(2.0 * math.pi * 138.0 * t) * 0.6
        screech = math.sin(2.0 * math.pi * (520.0 + 18.0 * math.sin(t * 9.0)) * t) * 0.12
        chase.append((s1 * 0.4 + s2 * 0.25 + screech) * pulse * 0.55)
    write_wav(os.path.join(AUD_DIR, "chase_drone.wav"), chase, sr)

    # 3. Heartbeat (1s loop)
    n = int(sr * 1.0)
    hb = []
    for i in range(n):
        t = i / sr
        env1 = math.exp(-((t - 0.12) / 0.045) ** 2)
        env2 = math.exp(-((t - 0.30) / 0.040) ** 2) * 0.72
        val = (env1 + env2) * math.sin(2.0 * math.pi * 52.0 * t)
        hb.append(val * 0.85)
    write_wav(os.path.join(AUD_DIR, "heartbeat.wav"), hb, sr)

    # 4. Footstep wood
    n = int(sr * 0.18)
    fs = []
    for i in range(n):
        t = i / sr
        env = math.exp(-t * 28.0)
        thump = math.sin(2.0 * math.pi * (120.0 - t * 250.0) * t)
        click = rng.uniform(-0.35, 0.35) * math.exp(-t * 65.0)
        fs.append((thump * 0.65 + click) * env * 0.7)
    write_wav(os.path.join(AUD_DIR, "footstep_wood.wav"), fs, sr)

    # 5. Door creak
    n = int(sr * 0.85)
    creak = []
    for i in range(n):
        t = i / sr
        env = math.sin(math.pi * t / 0.85)
        freq = 320.0 + 180.0 * math.sin(t * 9.0) + 90.0 * t
        s = math.sin(2.0 * math.pi * freq * t) + 0.4 * math.sin(2.0 * math.pi * freq * 2.03 * t)
        grit = 0.7 + 0.3 * math.sin(2.0 * math.pi * 43.0 * t)
        creak.append(s * env * grit * 0.32)
    write_wav(os.path.join(AUD_DIR, "door_creak.wav"), creak, sr)

    # 6. Door slam / heavy bang
    n = int(sr * 0.6)
    slam = []
    for i in range(n):
        t = i / sr
        env = math.exp(-t * 9.0)
        boom = math.sin(2.0 * math.pi * (85.0 * math.exp(-t * 4.0) + 32.0) * t)
        noise = rng.uniform(-1.0, 1.0) * math.exp(-t * 18.0) * 0.55
        slam.append((boom * 0.85 + noise) * env * 0.9)
    write_wav(os.path.join(AUD_DIR, "door_slam.wav"), slam, sr)

    # 7. Pickup chime (subtle eerie glass tone)
    n = int(sr * 0.32)
    pk = []
    for i in range(n):
        t = i / sr
        env = math.exp(-t * 10.0)
        pk.append((math.sin(2.0 * math.pi * 660.0 * t) * 0.5 + math.sin(2.0 * math.pi * 990.0 * t) * 0.25) * env * 0.45)
    write_wav(os.path.join(AUD_DIR, "pickup.wav"), pk, sr)

    # 8. Lock unlock / metal clank
    n = int(sr * 0.4)
    lk = []
    for i in range(n):
        t = i / sr
        env = math.exp(-t * 12.0)
        lk.append((math.sin(2.0 * math.pi * 480.0 * t) + math.sin(2.0 * math.pi * 1120.0 * t) * 0.4 + rng.uniform(-0.2, 0.2)) * env * 0.45)
    write_wav(os.path.join(AUD_DIR, "unlock.wav"), lk, sr)

    # 9. Jumpscare sting
    n = int(sr * 1.4)
    js = []
    for i in range(n):
        t = i / sr
        env = math.exp(-t * 2.4)
        s = (
            math.sin(2.0 * math.pi * 190.0 * t) * 0.45
            + math.sin(2.0 * math.pi * 612.0 * t) * 0.35
            + math.sin(2.0 * math.pi * 877.0 * t) * 0.3
            + rng.uniform(-0.5, 0.5) * math.exp(-t * 6.0)
        )
        js.append(s * env * 0.85)
    write_wav(os.path.join(AUD_DIR, "jumpscare.wav"), js, sr)

    # 10. Thunder rumble
    n = int(sr * 3.2)
    lp = 0.0
    th = []
    for i in range(n):
        t = i / sr
        env = min(1.0, t * 12.0) * math.exp(-t * 1.1)
        wn = rng.uniform(-1.0, 1.0)
        lp = lp * 0.96 + wn * 0.04
        th.append(lp * 5.0 * env * 0.75)
    write_wav(os.path.join(AUD_DIR, "thunder.wav"), th, sr)

    # 11. Flashlight click
    n = int(sr * 0.06)
    cl = [((1.0 if i < 200 else -0.6) * math.exp(-i / 220.0) + rng.uniform(-0.3, 0.3) * math.exp(-i / 180.0)) * 0.6 for i in range(n)]
    write_wav(os.path.join(AUD_DIR, "click.wav"), cl, sr)

    # 12. Stun / weapon hit
    n = int(sr * 0.55)
    st = []
    for i in range(n):
        t = i / sr
        env = math.exp(-t * 7.5)
        st.append((math.sin(2.0 * math.pi * (240.0 * math.exp(-t * 5.0) + 60.0) * t) + rng.uniform(-0.4, 0.4) * math.exp(-t * 16.0)) * env * 0.85)
    write_wav(os.path.join(AUD_DIR, "weapon_hit.wav"), st, sr)

    # 13. Bottle shatter / decoy noise
    n = int(sr * 0.5)
    sh = []
    for i in range(n):
        t = i / sr
        env = math.exp(-t * 10.0)
        val = (rng.uniform(-1.0, 1.0) * 0.5 + math.sin(2.0 * math.pi * 2400.0 * t) * 0.25 + math.sin(2.0 * math.pi * 3800.0 * t) * 0.2)
        sh.append(val * env * 0.65)
    write_wav(os.path.join(AUD_DIR, "glass_break.wav"), sh, sr)

    # 14. Whisper / eerie sigh for cutscenes
    n = int(sr * 2.2)
    lp = 0.0
    wh = []
    for i in range(n):
        t = i / sr
        env = math.sin(math.pi * t / 2.2)
        wn = rng.uniform(-1.0, 1.0)
        lp = lp * 0.82 + wn * 0.18
        form = 0.5 + 0.5 * math.sin(2.0 * math.pi * 2.2 * t)
        wh.append(lp * env * form * 0.48)
    write_wav(os.path.join(AUD_DIR, "whisper.wav"), wh, sr)

    # 15. Car engine roar (Ending 2)
    n = int(sr * 2.5)
    car = []
    for i in range(n):
        t = i / sr
        freq = 48.0 + t * 42.0
        env = min(1.0, t * 5.0) * (1.0 - max(0.0, (t - 2.0) / 0.5))
        s = math.sin(2.0 * math.pi * freq * t) + 0.45 * math.sin(2.0 * math.pi * freq * 2.0 * t) + rng.uniform(-0.15, 0.15)
        car.append(s * env * 0.45)
    write_wav(os.path.join(AUD_DIR, "car_engine.wav"), car, sr)

    # 16. Sunrise / Ending relief chord (Ending 3)
    n = int(sr * 3.5)
    ch = []
    for i in range(n):
        t = i / sr
        env = min(1.0, t * 1.5) * math.exp(-t * 0.55)
        s = (
            math.sin(2.0 * math.pi * 261.63 * t)
            + math.sin(2.0 * math.pi * 329.63 * t) * 0.7
            + math.sin(2.0 * math.pi * 392.00 * t) * 0.65
            + math.sin(2.0 * math.pi * 523.25 * t) * 0.45
        )
        ch.append(s * env * 0.28)
    write_wav(os.path.join(AUD_DIR, "ending_chord.wav"), ch, sr)

    print("Audio done!")


if __name__ == "__main__":
    generate_textures()
    generate_audio()
