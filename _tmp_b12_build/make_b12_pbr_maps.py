import os, bpy
import numpy as np

OUT = r"E:\0_correption_redo\godot_client\textures\buildings\secret_backroom_shed"
os.makedirs(OUT, exist_ok=True)


def save_png(arr, path, is_color=True):
    h, w, c = arr.shape
    img = bpy.data.images.new(os.path.basename(path), width=w, height=h, alpha=(c == 4), float_buffer=False)
    img.colorspace_settings.name = 'sRGB' if is_color else 'Non-Color'
    flipped = np.flipud(arr)
    if c == 3:
        rgba = np.ones((h, w, 4), dtype=np.float32)
        rgba[..., :3] = flipped
    else:
        rgba = flipped.astype(np.float32)
    img.pixels.foreach_set(np.clip(rgba, 0.0, 1.0).ravel())
    img.filepath_raw = path
    img.file_format = 'PNG'
    img.save()
    bpy.data.images.remove(img)


def load_png(path):
    img = bpy.data.images.load(path, check_existing=False)
    w, h = img.size
    buf = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(buf)
    bpy.data.images.remove(img)
    return np.flipud(buf.reshape((h, w, 4)))


def height_to_normal(height_2d, strength=3.0):
    gx = (np.roll(height_2d, -1, axis=1) - np.roll(height_2d, 1, axis=1)) * 0.5 * strength
    gy = (np.roll(height_2d, -1, axis=0) - np.roll(height_2d, 1, axis=0)) * 0.5 * strength
    nx, ny, nz = -gx, gy, np.ones_like(height_2d)
    inv = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz + 1e-8)
    return np.clip(np.stack([nx * inv * 0.5 + 0.5, ny * inv * 0.5 + 0.5, nz * inv * 0.5 + 0.5], axis=-1), 0.0, 1.0)


def fbm_tileable(h, w, seed=1, octaves=(3, 6, 12, 24)):
    rng = np.random.default_rng(seed)
    acc = np.zeros((h, w), dtype=np.float32)
    amp, tot = 0.5, 0.0
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u, v = xx / w * 2.0 * np.pi, yy / h * 2.0 * np.pi
    for freq in octaves:
        for _ in range(3):
            fx = rng.integers(1, max(2, freq))
            fy = rng.integers(1, max(2, freq))
            acc += amp * np.sin(u * fx + v * fy + rng.uniform(0, 2 * np.pi))
            tot += amp
        amp *= 0.55
    return np.clip((acc / (tot + 1e-6)) * 0.5 + 0.5, 0.0, 1.0)


# 1. No-Entry Wooden Plank Normal + Roughness
alb = load_png(os.path.join(OUT, "b12_sign_no_entry_albedo.png"))
h, w, _ = alb.shape
lum = 0.299 * alb[..., 0] + 0.587 * alb[..., 1] + 0.114 * alb[..., 2]
rng = np.random.default_rng(1210)
grain = rng.normal(0.0, 0.035, (h, w)).astype(np.float32) + np.repeat(rng.normal(0.0, 0.04, (h, 1)).astype(np.float32), w, axis=1)
h_sign = np.clip(0.5 + (lum - 0.5) * 0.24 + grain, 0.0, 1.0)
save_png(height_to_normal(h_sign, strength=2.2), os.path.join(OUT, "b12_sign_no_entry_normal.png"), is_color=False)
r_sign = np.clip(0.84 - (lum - 0.5) * 0.15 + grain * 0.5, 0.55, 0.96)
save_png(np.stack([r_sign, r_sign, r_sign], axis=-1), os.path.join(OUT, "b12_sign_no_entry_roughness.png"), is_color=False)

# 2. Sun-Faded Woven Bangladeshi Blue Tarpaulin (512 x 512, POM weave + folds + dust!)
S = 512
yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
u, v = xx / S, yy / S
# Fine cross-woven polyethylene tarp grid + diagonal fold creases
weave = 0.5 + 0.25 * np.sin(u * 88.0 * 2.0 * np.pi) + 0.25 * np.sin(v * 88.0 * 2.0 * np.pi)
folds = fbm_tileable(S, S, seed=1215, octaves=(2, 4, 8, 16))
dust = np.clip((fbm_tileable(S, S, seed=1222, octaves=(3, 7, 14)) - 0.52) * 2.2, 0.0, 1.0)
tarp_h = np.clip(weave * 0.35 + folds * 0.65, 0.0, 1.0)

# Authentic faded Bangladeshi tarp blue (#204672) with sunlit crease bleaching & earthy dust!
tr = np.clip(0.11 + folds * 0.12 + dust * 0.28 + weave * 0.03, 0.0, 1.0)
tg = np.clip(0.24 + folds * 0.16 + dust * 0.24 + weave * 0.04, 0.0, 1.0)
tb = np.clip(0.42 + folds * 0.18 + dust * 0.10 + weave * 0.05, 0.0, 1.0)
save_png(np.stack([tr, tg, tb], axis=-1), os.path.join(OUT, "b12_blue_tarp_albedo.png"), is_color=True)
save_png(height_to_normal(tarp_h, strength=3.2), os.path.join(OUT, "b12_blue_tarp_normal.png"), is_color=False)
trgh = np.clip(0.56 + dust * 0.30 - weave * 0.08, 0.36, 0.92)
save_png(np.stack([trgh, trgh, trgh], axis=-1), os.path.join(OUT, "b12_blue_tarp_roughness.png"), is_color=False)
save_png(np.stack([tarp_h, tarp_h, tarp_h], axis=-1), os.path.join(OUT, "b12_blue_tarp_height.png"), is_color=False)

# 3. Weathered 200L Rusty Steel Oil Drum (512 x 512, matching concept art: rusty dark brown/teal + faded white center band!)
rust_n = fbm_tileable(S, S, seed=1230, octaves=(3, 7, 15, 30))
streaks = fbm_tileable(S, S, seed=1231, octaves=(12, 24)) * 0.5 + np.repeat(fbm_tileable(1, S, seed=1232, octaves=(8, 16)), S, axis=0) * 0.5
# Center off-white painted band (v = 0.35..0.64)
in_band = (v > 0.35) & (v < 0.64)
rust_mask = np.clip((rust_n * 0.72 + streaks * 0.28 - 0.38) * 2.4, 0.0, 1.0)
# Base dark oxidized industrial drum iron/slate vs faded chalky center stripe vs burnt sienna rust
base_r = np.where(in_band, 0.66, 0.22)
base_g = np.where(in_band, 0.64, 0.24)
base_b = np.where(in_band, 0.60, 0.26)
dr = base_r * (1.0 - rust_mask) + (0.44 + rust_n * 0.14) * rust_mask
dg = base_g * (1.0 - rust_mask) + (0.21 + rust_n * 0.08) * rust_mask
db = base_b * (1.0 - rust_mask) + (0.11 + rust_n * 0.05) * rust_mask
drum_h = np.clip(0.55 - rust_mask * 0.28 + (rust_n - 0.5) * 0.20, 0.0, 1.0)
drum_rgh = np.clip(0.46 + rust_mask * 0.44, 0.35, 0.94)
drum_met = np.clip(0.74 * (1.0 - rust_mask * 0.85), 0.05, 0.80)

save_png(np.stack([dr, dg, db], axis=-1), os.path.join(OUT, "b12_oil_drum_albedo.png"), is_color=True)
save_png(height_to_normal(drum_h, strength=2.6), os.path.join(OUT, "b12_oil_drum_normal.png"), is_color=False)
save_png(np.stack([drum_rgh, drum_rgh, drum_rgh], axis=-1), os.path.join(OUT, "b12_oil_drum_roughness.png"), is_color=False)
save_png(np.stack([drum_met, drum_met, drum_met], axis=-1), os.path.join(OUT, "b12_oil_drum_metallic.png"), is_color=False)

# Also inspect reusable handtruck object names
ht_blend = r"E:\0_correption_redo\assets\models_3d\props\medicine_shed_props\shed_steel_racks_and_handtruck.blend"
with bpy.data.libraries.load(ht_blend) as (df, _):
    print("HANDTRUCK_OBJS:", [n for n in df.objects if "Hand" in n or "Truck" in n or "Trolley" in n or "Cart" in n or "B19" in n])

print("B12_PBR_MAPS_GENERATED=TRUE")
