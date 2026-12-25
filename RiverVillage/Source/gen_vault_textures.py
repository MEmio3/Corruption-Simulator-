import os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RV = r"E:\0_CorruptionSimulator\RiverVillage"
TEX_DIR = os.path.join(RV, "Textures")
GODOT_TEX = os.path.join(RV, "GodotKit", "Textures")
LAYERS = os.path.join(RV, "QA", "tex_layers")

def save_pair(name, color_img, height_arr, normal_strength=2.2):
    h = height_arr.astype(np.float32)
    hp = np.pad(h, 1, mode='edge')
    gx = (hp[1:-1, 2:] - hp[1:-1, :-2]) * 0.5
    gy = (hp[2:, 1:-1] - hp[:-2, 1:-1]) * 0.5
    nx = -gx * normal_strength; ny = gy * normal_strength; nz = np.ones_like(h)
    inv = 1.0 / np.sqrt(nx*nx + ny*ny + nz*nz + 1e-8)
    n_rgb = np.stack([(nx*inv*0.5 + 0.5)*255.0, (ny*inv*0.5 + 0.5)*255.0, (nz*inv*0.5 + 0.5)*255.0], axis=-1)
    n_img = Image.fromarray(np.clip(n_rgb, 0, 255).astype(np.uint8))
    c_rgb = color_img.convert("RGB")
    for d in (TEX_DIR, GODOT_TEX):
        c_rgb.save(os.path.join(d, f"{name}_Color.png"), optimize=True)
        n_img.save(os.path.join(d, f"{name}_Normal.png"), optimize=True)
    print(f"Saved {name}_Color.png & {name}_Normal.png ({c_rgb.size})")

def tileable_fbm(H, W, freqs=(4, 8, 16, 32), seed=42):
    rng = np.random.default_rng(seed)
    acc = np.zeros((H, W), dtype=np.float32); amp, norm = 1.0, 0.0
    yy = np.linspace(0, 1, H, endpoint=False)[:, None]; xx = np.linspace(0, 1, W, endpoint=False)[None, :]
    for f in freqs:
        grid = rng.uniform(-1.0, 1.0, (f, f)).astype(np.float32)
        gx, gy = xx*f, yy*f
        x0 = np.floor(gx).astype(np.int32)%f; y0 = np.floor(gy).astype(np.int32)%f
        x1 = (x0+1)%f; y1 = (y0+1)%f
        tx = gx - np.floor(gx); ty = gy - np.floor(gy)
        sx = tx*tx*(3-2*tx); sy = ty*ty*(3-2*ty)
        val = (grid[y0,x0]*(1-sx)+grid[y0,x1]*sx)*(1-sy) + (grid[y1,x0]*(1-sx)+grid[y1,x1]*sx)*sy
        acc += val*amp; norm += amp; amp *= 0.52
    acc /= max(norm, 1e-6)
    return (acc - acc.min()) / (acc.max() - acc.min() + 1e-6)

def draw_rivet(dc, dh, cx, cy, r=7):
    dc.ellipse([cx-r, cy-r, cx+r, cy+r], fill=(82, 92, 88), outline=(32, 38, 36), width=2)
    dc.ellipse([cx-r+2, cy-r+2, cx+r-3, cy+r-3], fill=(108, 118, 112))
    dh.ellipse([cx-r, cy-r, cx+r, cy+r], fill=215)

W, H = 1024, 1024
col = Image.new("RGBA", (W, H), (44, 62, 58, 255))
h_img = Image.new("L", (W, H), 128)
dc = ImageDraw.Draw(col); dh = ImageDraw.Draw(h_img)

# --- TL (0..512, 0..512): Fortified Cast-Iron Safe Door + Brass Badge + 0-90 Combination Dial! ---
n_sf = tileable_fbm(512, 512, freqs=(8, 16, 48), seed=701)
sf = np.zeros((512, 512, 3), dtype=np.float32)
sf[:, :, 0] = 44 + (n_sf - 0.5)*20
sf[:, :, 1] = 66 + (n_sf - 0.5)*22
sf[:, :, 2] = 60 + (n_sf - 0.5)*20
col.paste(Image.fromarray(np.clip(sf, 0, 255).astype(np.uint8)), (0, 0))
h_img.paste(Image.fromarray(np.clip(128 + (n_sf - 0.5)*20, 0, 255).astype(np.uint8)), (0, 0))

# Outer riveted armor flange & inner recessed safe door seam
dc.rectangle([12, 12, 500, 500], outline=(28, 40, 36), width=8)
dc.rectangle([28, 28, 484, 484], outline=(188, 152, 74), width=4)
dh.rectangle([12, 12, 500, 500], outline=88, width=8)
dh.rectangle([28, 28, 484, 484], outline=188, width=4)
for rx in range(44, 480, 54):
    draw_rivet(dc, dh, rx, 20, 6); draw_rivet(dc, dh, rx, 492, 6)
for ry in range(44, 480, 54):
    draw_rivet(dc, dh, 20, ry, 6); draw_rivet(dc, dh, 492, ry, 6)

# Brass manufacturer crest plate at top (x:86..426, y:44..112)
dc.rounded_rectangle([86, 44, 426, 112], radius=8, fill=(208, 168, 76), outline=(88, 64, 28), width=3)
dh.rounded_rectangle([86, 44, 426, 112], radius=8, fill=194, outline=96, width=3)
draw_rivet(dc, dh, 102, 78, 5); draw_rivet(dc, dh, 410, 78, 5)

# Crisp 0-90 Combination Dial Ring centered at (256, 286), outer radius 150!
cx, cy = 256, 286
dc.ellipse([cx-152, cy-152, cx+152, cy+152], fill=(198, 160, 74), outline=(72, 52, 24), width=5)
dc.ellipse([cx-138, cy-138, cx+138, cy+138], fill=(24, 30, 28), outline=(228, 190, 96), width=3)
dc.ellipse([cx-90, cy-90, cx+90, cy+90], fill=(42, 52, 48), outline=(176, 140, 68), width=4)
dh.ellipse([cx-152, cy-152, cx+152, cy+152], outline=216, width=8)
dh.ellipse([cx-138, cy-138, cx+138, cy+138], fill=104)
# 50 precision engraved radial dial tick marks!
for k in range(50):
    a = math.radians(k * 7.2 - 90.0)
    r_in = 128 if (k % 5 == 0) else 132
    dc.line([cx+math.cos(a)*r_in, cy+math.sin(a)*r_in, cx+math.cos(a)*137, cy+math.sin(a)*137],
            fill=(244, 224, 168) if (k % 5 == 0) else (164, 152, 128), width=3 if (k % 5 == 0) else 1)
# Red index triangle at 12 o'clock
dc.polygon([(cx, cy-134), (cx-11, cy-154), (cx+11, cy-154)], fill=(196, 44, 34))
col.alpha_composite(Image.open(os.path.join(LAYERS, "vault_door_text.png")).convert("RGBA"), (0, 0))

# --- TR (512..1024, 0..512): Cash Deposit Flap Front (top) + 1000-Taka Banknote Stack (bottom) ---
dc.rectangle([512, 0, 1024, 256], fill=(38, 56, 52))
dc.rounded_rectangle([526, 14, 1010, 242], radius=8, fill=(42, 62, 58), outline=(212, 174, 84), width=5)
dc.rounded_rectangle([538, 26, 998, 230], radius=4, outline=(156, 124, 58), width=2)
dh.rounded_rectangle([526, 14, 1010, 242], radius=8, fill=148, outline=208, width=5)
for rx, ry in [(548, 36), (988, 36), (548, 220), (988, 220)]: draw_rivet(dc, dh, rx, ry, 6)

# 1000-Taka Bangladeshi Banknote (x: 520..1016, y: 266..504)
dc.rectangle([512, 256, 1024, 512], fill=(228, 206, 212))
dc.rectangle([524, 268, 1012, 500], fill=(236, 214, 222), outline=(124, 42, 74), width=6)
dc.rectangle([536, 280, 1000, 488], outline=(168, 76, 104), width=2)
# Paper currency strap band wrapping the middle!
dc.rectangle([718, 268, 818, 500], fill=(242, 226, 174), outline=(172, 134, 62), width=3)
dh.rectangle([718, 268, 818, 500], fill=176, outline=196, width=3)
col.alpha_composite(Image.open(os.path.join(LAYERS, "vault_flap_text.png")).convert("RGBA"), (512, 0))

# --- BL (0..512, 512..1024): 4 Removable Team Vault Plates (V1 Gold, V2 Teal, V3 Crimson, V4 Indigo)! ---
plate_colors = [
    ((118, 78, 24), (224, 184, 88), 0, 512),     # V1
    ((28, 78, 76),  (224, 184, 88), 256, 512),   # V2
    ((118, 34, 34), (224, 184, 88), 0, 768),     # V3
    ((38, 50, 88),  (224, 184, 88), 256, 768),   # V4
]
for bg_c, bd_c, ox, oy in plate_colors:
    dc.rectangle([ox, oy, ox+256, oy+256], fill=bg_c)
    dc.rounded_rectangle([ox+12, oy+12, ox+244, oy+244], radius=10, fill=bg_c, outline=bd_c, width=6)
    dc.rounded_rectangle([ox+22, oy+22, ox+234, oy+234], radius=6, outline=(164, 132, 66), width=2)
    dh.rounded_rectangle([ox+12, oy+12, ox+244, oy+244], radius=10, fill=146, outline=208, width=6)
    for rx, ry in [(ox+32, oy+32), (ox+224, oy+32), (ox+32, oy+224), (ox+224, oy+224)]:
        draw_rivet(dc, dh, rx, ry, 6)
col.alpha_composite(Image.open(os.path.join(LAYERS, "vault_plates_text.png")).convert("RGBA"), (0, 512))

# --- BR (512..1024, 512..1024): Vault Warning Notice Board ---
n_w = tileable_fbm(512, 512, freqs=(8, 24), seed=704)
wn = np.zeros((512, 512, 3), dtype=np.float32)
wn[:, :, 0] = 238 + (n_w - 0.5)*16; wn[:, :, 1] = 228 + (n_w - 0.5)*16; wn[:, :, 2] = 198 + (n_w - 0.5)*18
col.paste(Image.fromarray(np.clip(wn, 0, 255).astype(np.uint8)), (512, 512))
h_img.paste(Image.fromarray(np.clip(128 + (n_w - 0.5)*10, 0, 255).astype(np.uint8)), (512, 512))
dc.rectangle([526, 526, 1010, 1010], outline=(38, 59, 56), width=6)
dc.rectangle([534, 534, 1002, 636], fill=(38, 59, 56))
dc.rectangle([534, 894, 1002, 976], fill=(138, 90, 30))
col.alpha_composite(Image.open(os.path.join(LAYERS, "vault_warn_text.png")).convert("RGBA"), (512, 512))

h_smooth = h_img.filter(ImageFilter.GaussianBlur(radius=0.85))
save_pair("VaultAtlas", col, np.array(h_smooth), normal_strength=2.2)
print("VAULT_TEXTURES_READY")
