import os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RV = r"E:\0_CorruptionSimulator\RiverVillage"
TEX_DIR = os.path.join(RV, "Textures")
GODOT_TEX = os.path.join(RV, "GodotKit", "Textures")
LAYERS = os.path.join(RV, "QA", "tex_layers")

def save_pair(name, color_img, height_arr, normal_strength=2.2, tileable=False):
    h = height_arr.astype(np.float32)
    if tileable:
        gx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * 0.5
        gy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * 0.5
    else:
        hp = np.pad(h, 1, mode='edge')
        gx = (hp[1:-1, 2:] - hp[1:-1, :-2]) * 0.5
        gy = (hp[2:, 1:-1] - hp[:-2, 1:-1]) * 0.5
    nx = -gx * normal_strength
    ny =  gy * normal_strength  # OpenGL +Y up
    nz = np.ones_like(h)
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
    acc = np.zeros((H, W), dtype=np.float32)
    amp, norm = 1.0, 0.0
    yy = np.linspace(0, 1, H, endpoint=False)[:, None]
    xx = np.linspace(0, 1, W, endpoint=False)[None, :]
    for f in freqs:
        grid = rng.uniform(-1.0, 1.0, (f, f)).astype(np.float32)
        gx, gy = xx * f, yy * f
        x0 = np.floor(gx).astype(np.int32) % f; y0 = np.floor(gy).astype(np.int32) % f
        x1 = (x0 + 1) % f; y1 = (y0 + 1) % f
        tx = gx - np.floor(gx); ty = gy - np.floor(gy)
        sx = tx*tx*(3 - 2*tx); sy = ty*ty*(3 - 2*ty)
        val = (grid[y0, x0]*(1-sx) + grid[y0, x1]*sx)*(1-sy) + (grid[y1, x0]*(1-sx) + grid[y1, x1]*sx)*sy
        acc += val * amp; norm += amp; amp *= 0.52
    acc /= max(norm, 1e-6)
    return (acc - acc.min()) / (acc.max() - acc.min() + 1e-6)

def draw_screw(dc, dh, cx, cy, r=8):
    dc.ellipse([cx-r, cy-r, cx+r, cy+r], fill=(165, 142, 86), outline=(74, 56, 28), width=2)
    dc.line([cx-r+2, cy-r+3, cx+r-2, cy+r-3], fill=(54, 42, 22), width=2)
    dh.ellipse([cx-r, cy-r, cx+r, cy+r], fill=208)
    dh.line([cx-r+2, cy-r+3, cx+r-2, cy+r-3], fill=82, width=2)

# ==============================================================================
# 1. C4Hall_Color.png + C4Hall_Normal.png (1024 x 1024)
#    TL (0..512, 0..512): Civic Hearing Seal Banner (scales of justice on crimson velvet!)
#    TR (512..1024, 0..512): Public Complaint Box Front (stenciled teak & brass!)
#    BL (0..512, 512..1024): Carved Rosewood Magistrate Bench Paneling + Brass Plaque!
#    BR (512..1024, 512..1024): Court Cause List Notice Board!
# ==============================================================================
def build_c4_atlas():
    W, H = 1024, 1024
    col = Image.new("RGBA", (W, H), (80, 32, 34, 255))
    h_img = Image.new("L", (W, H), 128)
    dc = ImageDraw.Draw(col); dh = ImageDraw.Draw(h_img)

    # --- TL: Civic Hearing Seal Banner (0..512, 0..512) ---
    n_vel = tileable_fbm(512, 512, freqs=(8, 16, 48), seed=401)
    yy_v = np.linspace(0, 6*math.tau, 512)[None, :]
    fold = np.sin(yy_v) * 0.5 + 0.5
    v_rgb = np.zeros((512, 512, 3), dtype=np.float32)
    v_rgb[:, :, 0] = 112 + (n_vel - 0.5)*18 + (fold - 0.5)*14
    v_rgb[:, :, 1] = 34  + (n_vel - 0.5)*10 + (fold - 0.5)*8
    v_rgb[:, :, 2] = 38  + (n_vel - 0.5)*10 + (fold - 0.5)*8
    col.paste(Image.fromarray(np.clip(v_rgb, 0, 255).astype(np.uint8)), (0, 0))
    h_img.paste(Image.fromarray(np.clip(128 + (fold - 0.5)*22 + (n_vel - 0.5)*12, 0, 255).astype(np.uint8)), (0, 0))
    # Gold braided double border
    dc.rectangle([16, 16, 496, 496], outline=(218, 174, 82), width=7)
    dc.rectangle([28, 28, 484, 484], outline=(168, 128, 56), width=3)
    dh.rectangle([16, 16, 496, 496], outline=186, width=7)
    # Central civic gold medallion + symmetrical Scales of Justice emblem!
    cx, cy = 256, 232
    dc.ellipse([cx-118, cy-118, cx+118, cy+118], fill=(32, 66, 70), outline=(228, 184, 88), width=7)
    dc.ellipse([cx-104, cy-104, cx+104, cy+104], outline=(182, 142, 66), width=3)
    dh.ellipse([cx-118, cy-118, cx+118, cy+118], outline=208, width=7)
    # Scales pillar, beam, chains & two dishes
    gold = (238, 198, 102)
    dc.rectangle([cx-6, cy-68, cx+6, cy+66], fill=gold)
    dc.rounded_rectangle([cx-46, cy+58, cx+46, cy+74], radius=6, fill=gold)
    dc.rectangle([cx-78, cy-54, cx+78, cy-44], fill=gold)
    dc.ellipse([cx-12, cy-78, cx+12, cy-54], fill=gold)
    for sx in (-66, 66):
        dc.line([cx+sx, cy-44, cx+sx-24, cy+14], fill=gold, width=3)
        dc.line([cx+sx, cy-44, cx+sx+24, cy+14], fill=gold, width=3)
        dc.chord([cx+sx-30, cy-4, cx+sx+30, cy+34], start=0, end=180, fill=gold)
    dh.rectangle([cx-6, cy-68, cx+6, cy+66], fill=202)
    dh.rectangle([cx-78, cy-54, cx+78, cy-44], fill=202)
    col.alpha_composite(Image.open(os.path.join(LAYERS, "c4_banner_text.png")).convert("RGBA"), (0, 0))

    # --- TR: Public Complaint Box Front (512..1024, 0..512) ---
    n_bx = tileable_fbm(512, 512, freqs=(8, 16, 32), seed=402)
    bx_rgb = np.zeros((512, 512, 3), dtype=np.float32)
    bx_rgb[:, :, 0] = 34 + (n_bx - 0.5)*16
    bx_rgb[:, :, 1] = 64 + (n_bx - 0.5)*20
    bx_rgb[:, :, 2] = 68 + (n_bx - 0.5)*20
    col.paste(Image.fromarray(np.clip(bx_rgb, 0, 255).astype(np.uint8)), (512, 0))
    h_img.paste(Image.fromarray(np.clip(128 + (n_bx - 0.5)*16, 0, 255).astype(np.uint8)), (512, 0))
    dc.rectangle([528, 16, 1008, 496], outline=(224, 184, 100), width=5)
    dc.rectangle([538, 26, 998, 486], outline=(156, 122, 62), width=2)
    dh.rectangle([528, 16, 1008, 496], outline=176, width=5)
    # Recessed lock hasp bay center + twin witness envelope icons
    dc.rounded_rectangle([718, 210, 818, 366], radius=6, fill=(24, 46, 50), outline=(176, 140, 74), width=3)
    dh.rounded_rectangle([718, 210, 818, 366], radius=6, fill=98, outline=162, width=3)
    for ex in (614, 922):
        dc.rectangle([ex-44, 254, ex+44, 316], outline=(232, 198, 122), width=3)
        dc.line([ex-44, 254, ex, 290, ex+44, 254], fill=(232, 198, 122), width=3)
    for rx, ry in [(548, 36), (988, 36), (548, 476), (988, 476)]:
        draw_screw(dc, dh, rx, ry, r=8)
    col.alpha_composite(Image.open(os.path.join(LAYERS, "c4_box_text.png")).convert("RGBA"), (512, 0))

    # --- BL: Carved Rosewood Magistrate Bench Paneling + Brass Nameplate (0..512, 512..1024) ---
    n_wd = tileable_fbm(512, 512, freqs=(4, 16, 48), seed=403)
    grain = np.roll(n_wd, 6, axis=0)*0.5 + n_wd*0.5
    wd_rgb = np.zeros((512, 512, 3), dtype=np.float32)
    wd_rgb[:, :, 0] = 92 + (grain - 0.5)*28
    wd_rgb[:, :, 1] = 50 + (grain - 0.5)*18
    wd_rgb[:, :, 2] = 30 + (grain - 0.5)*12
    col.paste(Image.fromarray(np.clip(wd_rgb, 0, 255).astype(np.uint8)), (0, 512))
    h_img.paste(Image.fromarray(np.clip(128 + (grain - 0.5)*20, 0, 255).astype(np.uint8)), (0, 512))
    # Top brass nameplate ("প্রধান বিচারক ও শুনানি মঞ্চ") at y=584..652
    dc.rounded_rectangle([54, 584, 458, 652], radius=6, fill=(204, 160, 74), outline=(88, 62, 26), width=3)
    dh.rounded_rectangle([54, 584, 458, 652], radius=6, fill=194, outline=96, width=3)
    for rx in (72, 440): draw_screw(dc, dh, rx, 618, r=6)
    # Three recessed carved wooden courtroom coffer panels below nameplate
    for pi in range(3):
        px0 = 26 + pi * 158; px1 = px0 + 144
        dc.rectangle([px0, 682, px1, 984], fill=(74, 38, 22), outline=(44, 22, 12), width=4)
        dc.rectangle([px0+14, 696, px1-14, 970], fill=(98, 54, 32), outline=(126, 76, 46), width=3)
        dh.rectangle([px0, 682, px1, 984], fill=92, outline=64, width=4)
        dh.rectangle([px0+14, 696, px1-14, 970], fill=166, outline=192, width=3)
    col.alpha_composite(Image.open(os.path.join(LAYERS, "c4_bench_text.png")).convert("RGBA"), (0, 512))

    # --- BR: Court Cause List Notice (512..1024, 512..1024) ---
    n_pp = tileable_fbm(512, 512, freqs=(8, 24), seed=404)
    pp_rgb = np.zeros((512, 512, 3), dtype=np.float32)
    pp_rgb[:, :, 0] = 240 + (n_pp - 0.5)*16
    pp_rgb[:, :, 1] = 228 + (n_pp - 0.5)*16
    pp_rgb[:, :, 2] = 198 + (n_pp - 0.5)*18
    col.paste(Image.fromarray(np.clip(pp_rgb, 0, 255).astype(np.uint8)), (512, 512))
    h_img.paste(Image.fromarray(np.clip(128 + (n_pp - 0.5)*10, 0, 255).astype(np.uint8)), (512, 512))
    dc.rectangle([526, 526, 1010, 1010], outline=(30, 68, 72), width=6)
    dc.rectangle([534, 534, 1002, 616], fill=(30, 68, 72))
    dc.rectangle([534, 916, 1002, 986], fill=(125, 37, 34))
    for ly in (718, 768, 818, 868):
        dc.line([552, ly, 984, ly], fill=(176, 166, 148), width=2)
    col.alpha_composite(Image.open(os.path.join(LAYERS, "c4_notice_text.png")).convert("RGBA"), (512, 512))

    h_smooth = h_img.filter(ImageFilter.GaussianBlur(radius=0.85))
    save_pair("C4Hall", col, np.array(h_smooth), normal_strength=2.2, tileable=False)

# ==============================================================================
# 2. M4VIP_Color.png + M4VIP_Normal.png (1024 x 1024)
#    TL (0..512, 0..512): Vintage Vespa/Bajaj Scooter Paint, Speedometer, Quilted Seat, Dhaka Metro 10-0420 Plate!
#    TR (512..1024, 0..512): Corrugated Interlocked Steel Roll-Up Garage Shutter!
#    BL (0..512, 512..1024): VIP Detention Cell Plaque (top half) + Woven Striped Gamcha/Chador Blanket (bottom half)!
#    BR (512..1024, 512..1024): Red-Flagged Audit Investigation Board + Sealed Audit File Cover!
# ==============================================================================
def build_m4_atlas():
    W, H = 1024, 1024
    col = Image.new("RGBA", (W, H), (70, 96, 98, 255))
    h_img = Image.new("L", (W, H), 128)
    dc = ImageDraw.Draw(col); dh = ImageDraw.Draw(h_img)

    # --- TL: Scooter Paint & Components (0..512, 0..512) ---
    # Upper-left (0..256, 0..256): Classic Bangladeshi vintage pistachio/seafoam scooter enamel with subtle wear
    n_sc = tileable_fbm(256, 256, freqs=(8, 24, 48), seed=420)
    sc_rgb = np.zeros((256, 256, 3), dtype=np.float32)
    sc_rgb[:, :, 0] = 74  + (n_sc - 0.5)*18
    sc_rgb[:, :, 1] = 148 + (n_sc - 0.5)*22
    sc_rgb[:, :, 2] = 136 + (n_sc - 0.5)*20
    col.paste(Image.fromarray(np.clip(sc_rgb, 0, 255).astype(np.uint8)), (0, 0))
    h_img.paste(Image.fromarray(np.clip(128 + (n_sc - 0.5)*12, 0, 255).astype(np.uint8)), (0, 0))
    # Subtle cream vintage stripe across bottom of paint patch
    dc.rectangle([0, 198, 256, 224], fill=(238, 226, 194))

    # Upper-right (256..512, 0..256): Vintage Scooter Speedometer Dial (circle centered 384, 128, r=108)
    dc.rectangle([256, 0, 512, 256], fill=(54, 56, 60))
    cx, cy, R = 384, 128, 108
    dc.ellipse([cx-R, cy-R, cx+R, cy+R], fill=(208, 206, 200), outline=(44, 44, 48), width=6)
    dc.ellipse([cx-R+12, cy-R+12, cx+R-12, cy+R-12], fill=(242, 236, 218), outline=(74, 70, 66), width=3)
    dh.ellipse([cx-R, cy-R, cx+R, cy+R], outline=212, width=8)
    for k in range(11):
        a = math.radians(-210 + k * 24)
        dc.line([cx+math.cos(a)*68, cy+math.sin(a)*68, cx+math.cos(a)*86, cy+math.sin(a)*86], fill=(38, 36, 36), width=4)
    # Red needle pointing to 0
    dc.line([cx, cy, cx-58, cy+34], fill=(196, 44, 34), width=5)
    dc.ellipse([cx-12, cy-12, cx+12, cy+12], fill=(64, 62, 60))

    # Lower-left (0..256, 256..512): Quilted dark brown vinyl scooter saddle leather!
    n_lt = tileable_fbm(256, 256, freqs=(16, 48), seed=421)
    lt_rgb = np.zeros((256, 256, 3), dtype=np.float32)
    lt_rgb[:, :, 0] = 68 + (n_lt - 0.5)*16
    lt_rgb[:, :, 1] = 44 + (n_lt - 0.5)*12
    lt_rgb[:, :, 2] = 32 + (n_lt - 0.5)*10
    col.paste(Image.fromarray(np.clip(lt_rgb, 0, 255).astype(np.uint8)), (0, 256))
    h_lt = np.full((256, 256), 144.0, dtype=np.float32) + (n_lt - 0.5)*14.0
    # Horizontal ribbed tuck-and-roll seat stitching!
    yy_s = np.linspace(0, 8*math.tau, 256)[:, None]
    h_lt += np.sin(yy_s) * 28.0
    h_img.paste(Image.fromarray(np.clip(h_lt, 0, 255).astype(np.uint8)), (0, 256))
    for sy in range(272, 504, 32):
        dc.line([0, sy, 256, sy], fill=(42, 26, 18), width=3)

    # Lower-right (256..512, 256..384): Bangladeshi Green License Plate "ঢাকা মেট্রো-হ ১০-০৪২০"
    dc.rounded_rectangle([262, 262, 506, 380], radius=10, fill=(104, 178, 114), outline=(28, 42, 32), width=5)
    dc.rounded_rectangle([270, 270, 498, 372], radius=6, outline=(28, 42, 32), width=2)
    dh.rounded_rectangle([262, 262, 506, 380], radius=10, fill=170, outline=216, width=5)
    col.alpha_composite(Image.open(os.path.join(LAYERS, "m4_plate_text.png")).convert("RGBA"), (256, 256))
    # Rubber tire tread strip (256..512, 384..512)
    dc.rectangle([256, 384, 512, 512], fill=(40, 40, 44))
    for tx in range(264, 512, 16):
        dc.line([tx, 384, tx+8, 448, tx, 512], fill=(24, 24, 26), width=5)
        dh.line([tx, 384, tx+8, 448, tx, 512], fill=72, width=5)

    # --- TR: Corrugated Steel Roll-Up Garage Shutter (512..1024, 0..512) ---
    n_sh = tileable_fbm(512, 512, freqs=(6, 16, 48), seed=422)
    yy_sh = np.linspace(0, 18 * math.tau, 512)[:, None]
    slat = np.sin(yy_sh)
    # Subtle industrial blue-grey galvanized steel + grime/rust near bottom edge
    y_norm = np.linspace(0, 1, 512)[:, None]
    rust_bot = np.clip((y_norm - 0.72) / 0.28, 0, 1) * n_sh
    sh_r = (118 + slat*18 + (n_sh - 0.5)*24)*(1-0.42*rust_bot) + 132*(0.42*rust_bot)
    sh_g = (126 + slat*18 + (n_sh - 0.5)*22)*(1-0.48*rust_bot) + 74*(0.48*rust_bot)
    sh_b = (132 + slat*18 + (n_sh - 0.5)*22)*(1-0.55*rust_bot) + 46*(0.55*rust_bot)
    col.paste(Image.fromarray(np.clip(np.stack([sh_r, sh_g, sh_b], axis=-1), 0, 255).astype(np.uint8)), (512, 0))
    h_sh = np.clip(128 + slat*68 + (n_sh - 0.5)*16, 0, 255).astype(np.uint8)
    h_img.paste(Image.fromarray(h_sh), (512, 0))
    # Dark horizontal slat joints + bottom steel pull-handle bar
    for k in range(18):
        sy = int((k + 0.5) * 512 / 18)
        dc.line([512, sy, 1024, sy], fill=(54, 58, 62), width=2)
    dc.rectangle([512, 486, 1024, 512], fill=(64, 68, 74), outline=(38, 40, 44), width=2)

    # --- BL: VIP Detention Cell Plaque (0..512, 512..768) + Striped Bangladeshi Gamcha/Chador Fabric (0..512, 768..1024) ---
    dc.rectangle([0, 512, 512, 768], fill=(38, 52, 74))
    dc.rounded_rectangle([14, 526, 498, 754], radius=10, fill=(38, 52, 74), outline=(222, 182, 92), width=6)
    dc.rounded_rectangle([24, 536, 488, 744], radius=6, outline=(168, 134, 66), width=2)
    dh.rounded_rectangle([14, 526, 498, 754], radius=10, fill=140, outline=208, width=6)
    for rx, ry in [(38, 550), (474, 550), (38, 730), (474, 730)]: draw_screw(dc, dh, rx, ry, r=8)
    col.alpha_composite(Image.open(os.path.join(LAYERS, "m4_vip_plaque_text.png")).convert("RGBA"), (0, 512))

    # Traditional woven Bangladeshi red-white-indigo striped chador/gamcha fabric for the VIP cot!
    n_fb = tileable_fbm(256, 512, freqs=(32, 64), seed=423)
    fb = np.zeros((256, 512, 3), dtype=np.float32)
    fb[:, :, 0] = 232; fb[:, :, 1] = 220; fb[:, :, 2] = 196
    for sx in range(0, 512, 64):
        fb[:, sx:sx+24, :] = [164, 46, 38]
        fb[:, sx+28:sx+34, :] = [38, 62, 82]
    for sy in range(0, 256, 64):
        fb[sy:sy+18, :, :] = fb[sy:sy+18, :, :]*0.55 + np.array([164, 46, 38])*0.45
    # Fine woven canvas texture
    xx_w = np.sin(np.linspace(0, 128*math.tau, 512))[None, :]
    yy_w = np.sin(np.linspace(0, 64*math.tau, 256))[:, None]
    weave = (xx_w * yy_w) * 10.0 + (n_fb - 0.5)*14.0
    fb = np.clip(fb + weave[:, :, None], 0, 255)
    col.paste(Image.fromarray(fb.astype(np.uint8)), (0, 768))
    h_img.paste(Image.fromarray(np.clip(128 + weave * 2.0, 0, 255).astype(np.uint8)), (0, 768))

    # --- BR: Audit Investigation Board (512..1024, 512..832) + Sealed Audit File Folder (512..1024, 832..1024) ---
    n_au = tileable_fbm(512, 512, freqs=(8, 24), seed=424)
    au = np.zeros((512, 512, 3), dtype=np.float32)
    au[:, :, 0] = 238 + (n_au - 0.5)*16
    au[:, :, 1] = 228 + (n_au - 0.5)*16
    au[:, :, 2] = 200 + (n_au - 0.5)*18
    col.paste(Image.fromarray(np.clip(au, 0, 255).astype(np.uint8)), (512, 512))
    h_img.paste(Image.fromarray(np.clip(128 + (n_au - 0.5)*10, 0, 255).astype(np.uint8)), (512, 512))
    # Board top header
    dc.rectangle([524, 524, 1012, 830], outline=(38, 54, 76), width=5)
    dc.rectangle([530, 530, 1006, 610], fill=(38, 54, 76))
    # Bottom half: kraft manila Audit File cover + red "সিলগালা" rubber stamp!
    dc.rectangle([524, 842, 774, 1012], fill=(214, 182, 128), outline=(112, 84, 48), width=4)
    dc.rectangle([786, 842, 1012, 1012], fill=(238, 228, 202), outline=(146, 36, 28), width=4)
    dc.ellipse([812, 858, 962, 966], outline=(168, 34, 28), width=5)
    dc.ellipse([818, 864, 956, 960], outline=(168, 34, 28), width=2)
    col.alpha_composite(Image.open(os.path.join(LAYERS, "m4_audit_text.png")).convert("RGBA"), (512, 512))

    h_smooth = h_img.filter(ImageFilter.GaussianBlur(radius=0.85))
    save_pair("M4VIP", col, np.array(h_smooth), normal_strength=2.2, tileable=False)

if __name__ == "__main__":
    build_c4_atlas()
    build_m4_atlas()
    print("ALL_C4M4_TEXTURES_READY")
