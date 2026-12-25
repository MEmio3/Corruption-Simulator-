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
    n_img = Image.fromarray(np.clip(n_rgb, 0, 255).astype(np.uint8), mode='RGB')
    c_rgb = color_img.convert('RGB')
    for d in (TEX_DIR, GODOT_TEX):
        c_rgb.save(os.path.join(d, f"{name}_Color.png"), optimize=True)
        n_img.save(os.path.join(d, f"{name}_Normal.png"), optimize=True)
    print(f"Saved {name}_Color.png & {name}_Normal.png ({c_rgb.size})")

def tileable_fbm(H, W, freqs=(4, 8, 16, 32, 64), seed=42):
    rng = np.random.default_rng(seed)
    acc = np.zeros((H, W), dtype=np.float32)
    amp = 1.0
    norm = 0.0
    yy = np.linspace(0, 1, H, endpoint=False)[:, None]
    xx = np.linspace(0, 1, W, endpoint=False)[None, :]
    for f in freqs:
        grid = rng.uniform(-1.0, 1.0, (f, f)).astype(np.float32)
        # Periodic bilinear/bicubic upsampling via FFT or PIL resize on wrapped grid
        gx = xx * f
        gy = yy * f
        x0 = np.floor(gx).astype(np.int32) % f
        y0 = np.floor(gy).astype(np.int32) % f
        x1 = (x0 + 1) % f
        y1 = (y0 + 1) % f
        tx = gx - np.floor(gx)
        ty = gy - np.floor(gy)
        sx = tx*tx*(3 - 2*tx)
        sy = ty*ty*(3 - 2*ty)
        v00 = grid[y0, x0]; v10 = grid[y0, x1]
        v01 = grid[y1, x0]; v11 = grid[y1, x1]
        val = (v00*(1-sx) + v10*sx)*(1-sy) + (v01*(1-sx) + v11*sx)*sy
        acc += val * amp
        norm += amp
        amp *= 0.52
    acc = acc / max(norm, 1e-6)
    return (acc - acc.min()) / (acc.max() - acc.min() + 1e-6)

def draw_screw(draw_c, draw_h, cx, cy, r=8, angle_deg=35):
    draw_c.ellipse([cx-r-1, cy-r-1, cx+r+1, cy+r+1], fill=(55, 50, 46))
    draw_c.ellipse([cx-r, cy-r, cx+r, cy+r], fill=(158, 152, 144), outline=(88, 82, 76), width=1)
    draw_c.ellipse([cx-r+2, cy-r+2, cx+r-3, cy+r-3], fill=(182, 176, 168))
    rad = math.radians(angle_deg)
    dx, dy = math.cos(rad)*(r-2), math.sin(rad)*(r-2)
    draw_c.line([cx-dx, cy-dy, cx+dx, cy+dy], fill=(48, 44, 40), width=2)
    # Height
    draw_h.ellipse([cx-r-1, cy-r-1, cx+r+1, cy+r+1], fill=115)
    draw_h.ellipse([cx-r, cy-r, cx+r, cy+r], fill=215)
    draw_h.line([cx-dx, cy-dy, cx+dx, cy+dy], fill=70, width=2)

# ==============================================================================
# 1. HotlinePhone_Color.png + HotlinePhone_Normal.png (1024 x 1024)
# ==============================================================================
def build_hotline_phone():
    W, H = 1024, 1024
    col = Image.new('RGBA', (W, H), (58, 42, 66, 255))
    h_img = Image.new('L', (W, H), 128)
    dc = ImageDraw.Draw(col)
    dh = ImageDraw.Draw(h_img)

    noise_a = tileable_fbm(H, W, freqs=(8, 16, 32, 64), seed=106)
    noise_fine = tileable_fbm(H, W, freqs=(32, 64, 128), seed=206)

    # --- QUADRANT A: Payphone Front Faceplate (x: 0..512, y: 0..640) ---
    # Brushed galvanized satin steel faceplate
    plate = np.zeros((640, 512, 3), dtype=np.float32)
    # Vertical subtle brush streaks + patina
    v_brush = np.tile(np.random.default_rng(106).normal(0, 5.5, (1, 512)), (640, 1))
    patina = noise_a[:640, :512]
    fine = noise_fine[:640, :512]
    plate[:, :, 0] = 176 + v_brush + (patina - 0.5)*26 + (fine - 0.5)*10
    plate[:, :, 1] = 172 + v_brush + (patina - 0.5)*24 + (fine - 0.5)*10
    plate[:, :, 2] = 165 + v_brush + (patina - 0.5)*22 + (fine - 0.5)*10
    # Subtle warm rust/dust smudge near outer edges and bottom
    yy = np.linspace(0, 1, 640)[:, None]
    xx = np.linspace(0, 1, 512)[None, :]
    edge_d = np.minimum(np.minimum(xx, 1-xx), np.minimum(yy, 1-yy))
    grime = np.clip(1.0 - edge_d / 0.08, 0, 1) * (0.55 + 0.45*patina)
    plate[:, :, 0] = plate[:, :, 0]*(1-0.28*grime) + 92*0.28*grime
    plate[:, :, 1] = plate[:, :, 1]*(1-0.30*grime) + 74*0.30*grime
    plate[:, :, 2] = plate[:, :, 2]*(1-0.32*grime) + 60*0.32*grime
    col.paste(Image.fromarray(np.clip(plate, 0, 255).astype(np.uint8)), (0, 0))

    h_plate = np.clip(138 + v_brush*1.2 + (fine - 0.5)*14, 0, 255).astype(np.uint8)
    h_img.paste(Image.fromarray(h_plate), (0, 0))

    # Outer beveled plate border line
    dc.rectangle([10, 10, 502, 630], outline=(98, 92, 86), width=3)
    dh.rectangle([10, 10, 502, 630], outline=96, width=4)
    dh.rectangle([14, 14, 498, 626], outline=162, width=2)

    # 6 perimeter slotted screws
    for sx, sy, ang in [(28, 28, 30), (484, 28, -45), (28, 320, 70), (484, 320, 15), (28, 612, -20), (484, 612, 55)]:
        draw_screw(dc, dh, sx, sy, r=9, angle_deg=ang)

    # Top Header Instruction Placard (x:46..466, y:34..186) with antique brass bezel
    dc.rounded_rectangle([40, 28, 472, 192], radius=8, fill=(176, 134, 62), outline=(88, 64, 30), width=3)
    dc.rounded_rectangle([48, 36, 464, 184], radius=5, fill=(64, 36, 80), outline=(218, 178, 92), width=2)
    # Subtle red accent stripe at bottom of header card
    dc.rectangle([50, 142, 462, 182], fill=(138, 40, 32))
    dh.rounded_rectangle([40, 28, 472, 192], radius=8, fill=190, outline=95, width=3)
    dh.rounded_rectangle([48, 36, 464, 184], radius=5, fill=118, outline=150, width=2)

    # Coin/Token Brass Slot Escutcheon (x:54..390, y:204..254)
    dc.rounded_rectangle([54, 202, 390, 256], radius=6, fill=(184, 140, 62), outline=(92, 68, 28), width=2)
    dc.rounded_rectangle([60, 206, 384, 252], radius=4, fill=(202, 158, 74))
    # Dark recessed slot
    dc.rounded_rectangle([94, 232, 350, 246], radius=3, fill=(22, 18, 16), outline=(105, 76, 32), width=2)
    dh.rounded_rectangle([54, 202, 390, 256], radius=6, fill=185, outline=105, width=2)
    dh.rounded_rectangle([94, 232, 350, 246], radius=3, fill=40, outline=110, width=2)

    # LED Indicator Chrome Ring at (434, 229)
    dc.ellipse([414, 209, 454, 249], fill=(120, 114, 108), outline=(58, 54, 50), width=2)
    dc.ellipse([420, 215, 448, 243], fill=(228, 110, 62), outline=(96, 42, 24), width=2)
    dc.ellipse([425, 220, 434, 229], fill=(255, 214, 170))
    dh.ellipse([414, 209, 454, 249], fill=200, outline=95, width=2)
    dh.ellipse([420, 215, 448, 243], fill=232)

    # Keypad Recessed Surround (x:86..426, y:272..562)
    dc.rounded_rectangle([84, 270, 428, 564], radius=10, fill=(76, 72, 70), outline=(44, 40, 38), width=3)
    dc.rounded_rectangle([90, 276, 422, 558], radius=7, fill=(56, 52, 52))
    dh.rounded_rectangle([84, 270, 428, 564], radius=10, fill=88, outline=65, width=3)

    # 12 Tactile Keypad Keys (exact match for 3D buttons!)
    # grid x0=102, y0=286, stepX=104, stepY=68, cellW=84, cellH=54
    for row in range(4):
        for col_i in range(3):
            kx = 102 + col_i * 104
            ky = 286 + row * 68
            idx = row * 3 + col_i
            # Extra warm finger-worn sheen on 1 (0), 6 (5), 0 (10)!
            worn = idx in (0, 5, 10)
            base_c = (232, 221, 198) if worn else (218, 210, 194)
            hi_c   = (244, 235, 216) if worn else (232, 225, 212)
            # Key well shadow
            dc.rounded_rectangle([kx-3, ky-3, kx+87, ky+57], radius=7, fill=(32, 28, 28))
            # Key outer bevel
            dc.rounded_rectangle([kx, ky, kx+84, ky+54], radius=6, fill=(156, 148, 136), outline=(88, 82, 76), width=2)
            # Key top face
            dc.rounded_rectangle([kx+4, ky+3, kx+80, ky+49], radius=4, fill=base_c)
            # Top-edge highlight
            dc.line([kx+8, ky+5, kx+76, ky+5], fill=hi_c, width=2)
            # Normal height for key bevel + concave thumb dish
            dh.rounded_rectangle([kx-3, ky-3, kx+87, ky+57], radius=7, fill=55)
            dh.rounded_rectangle([kx, ky, kx+84, ky+54], radius=6, fill=225)
            dh.rounded_rectangle([kx+7, ky+6, kx+77, ky+46], radius=4, fill=208)

    # Bottom Brass Service Serial Tag (x:96..416, y:578..614)
    dc.rounded_rectangle([94, 576, 418, 616], radius=4, fill=(186, 144, 68), outline=(92, 68, 28), width=2)
    dh.rounded_rectangle([94, 576, 418, 616], radius=4, fill=178, outline=100, width=2)
    for rx in (106, 406):
        dc.ellipse([rx-4, 592, rx+4, 600], fill=(120, 92, 42))
        dh.ellipse([rx-4, 592, rx+4, 600], fill=215)

    # Composite crisp Bengali faceplate text layer
    face_txt = Image.open(os.path.join(LAYERS, "phone_face_text.png")).convert('RGBA')
    col.alpha_composite(face_txt, (0, 0))

    # --- QUADRANT B: Handset Acoustic Grilles & Hammered Cast-Iron Enamel (x: 512..1024, y: 0..512) ---
    # B3 base fill: Hammered vintage charcoal-plum cast-iron enamel (subtle micro-hammered finish)
    ham_n = tileable_fbm(512, 512, freqs=(24, 48, 96), seed=306)
    ham_rgb = np.zeros((512, 512, 3), dtype=np.float32)
    ham_rgb[:, :, 0] = 74 + (ham_n - 0.5)*22
    ham_rgb[:, :, 1] = 62 + (ham_n - 0.5)*20
    ham_rgb[:, :, 2] = 84 + (ham_n - 0.5)*22
    col.paste(Image.fromarray(np.clip(ham_rgb, 0, 255).astype(np.uint8)), (512, 0))
    h_ham = np.clip(128 + (ham_n - 0.5)*26, 0, 255).astype(np.uint8)
    h_img.paste(Image.fromarray(h_ham), (512, 0))

    # B1: Circular Earpiece Grille (center 640, 128, radius 104 -> x:528..752, y:16..240)
    cx, cy, R = 640, 128, 104
    dc.ellipse([cx-R, cy-R, cx+R, cy+R], fill=(54, 48, 56), outline=(88, 80, 92), width=3)
    dh.ellipse([cx-R, cy-R, cx+R, cy+R], fill=175)
    for rr in (92, 78, 62):
        dc.ellipse([cx-rr, cy-rr, cx+rr, cy+rr], outline=(42, 38, 44), width=2)
        dh.ellipse([cx-rr, cy-rr, cx+rr, cy+rr], outline=140, width=2)
    dc.ellipse([cx-54, cy-54, cx+54, cy+54], fill=(48, 44, 50))
    dh.ellipse([cx-54, cy-54, cx+54, cy+54], fill=152)
    # Concentric speaker perforation holes
    ear_holes = [(0, 0)]
    for ring_r, count in [(16, 6), (32, 12), (46, 18)]:
        for k in range(count):
            a = math.tau * k / count
            ear_holes.append((ring_r * math.cos(a), ring_r * math.sin(a)))
    for hx, hy in ear_holes:
        dc.ellipse([cx+hx-5, cy+hy-5, cx+hx+5, cy+hy+5], fill=(14, 12, 14), outline=(76, 70, 78), width=1)
        dh.ellipse([cx+hx-5, cy+hy-5, cx+hx+5, cy+hy+5], fill=28)

    # B2: Circular Mouthpiece Grille (center 880, 128, radius 104 -> x:768..992, y:16..240)
    cx, cy, R = 880, 128, 104
    dc.ellipse([cx-R, cy-R, cx+R, cy+R], fill=(54, 48, 56), outline=(88, 80, 92), width=3)
    dh.ellipse([cx-R, cy-R, cx+R, cy+R], fill=178)
    for rr in (90, 72):
        dc.ellipse([cx-rr, cy-rr, cx+rr, cy+rr], outline=(78, 72, 82), width=2)
        dh.ellipse([cx-rr, cy-rr, cx+rr, cy+rr], outline=196, width=2)
    # Recessed mic cap with warm brass acoustic mesh glint
    dc.ellipse([cx-60, cy-60, cx+60, cy+60], fill=(44, 40, 46))
    dh.ellipse([cx-60, cy-60, cx+60, cy+60], fill=135)
    # Center acoustic disc + outer radial holes
    dc.ellipse([cx-18, cy-18, cx+18, cy+18], fill=(64, 54, 46), outline=(92, 78, 60), width=2)
    dh.ellipse([cx-18, cy-18, cx+18, cy+18], fill=165)
    for ring_r, count in [(30, 8), (48, 16)]:
        for k in range(count):
            a = math.tau * k / count
            hx, hy = ring_r * math.cos(a), ring_r * math.sin(a)
            dc.ellipse([cx+hx-6, cy+hy-6, cx+hx+6, cy+hy+6], fill=(16, 13, 12), outline=(82, 74, 72), width=1)
            dh.ellipse([cx+hx-6, cy+hy-6, cx+hx+6, cy+hy+6], fill=24)

    # --- QUADRANT C: Confidential Evidence Drop Box Front (x: 0..512, y: 640..1024) ---
    db_n = tileable_fbm(384, 512, freqs=(8, 16, 32, 64), seed=406)
    db_rgb = np.zeros((384, 512, 3), dtype=np.float32)
    db_rgb[:, :, 0] = 72 + (db_n - 0.5)*24
    db_rgb[:, :, 1] = 44 + (db_n - 0.5)*18
    db_rgb[:, :, 2] = 86 + (db_n - 0.5)*26
    # Subtle bottom-edge dust/rust wear
    yy_c = np.linspace(0, 1, 384)[:, None]
    bot_wear = np.clip((yy_c - 0.78)/0.22, 0, 1) * db_n
    db_rgb[:, :, 0] = db_rgb[:, :, 0]*(1-0.45*bot_wear) + 122*0.45*bot_wear
    db_rgb[:, :, 1] = db_rgb[:, :, 1]*(1-0.45*bot_wear) + 74*0.45*bot_wear
    db_rgb[:, :, 2] = db_rgb[:, :, 2]*(1-0.45*bot_wear) + 48*0.45*bot_wear
    col.paste(Image.fromarray(np.clip(db_rgb, 0, 255).astype(np.uint8)), (0, 640))
    h_db = np.clip(128 + (db_n - 0.5)*16, 0, 255).astype(np.uint8)
    h_img.paste(Image.fromarray(h_db), (0, 640))

    # Stenciled border & envelope icon on evidence box
    dc.rectangle([16, 656, 496, 1008], outline=(228, 198, 132), width=4)
    dc.rectangle([24, 664, 488, 1000], outline=(168, 132, 74), width=2)
    dh.rectangle([12, 652, 500, 1012], outline=162, width=4)
    # Recessed hasp mounting plate center
    dc.rounded_rectangle([206, 782, 306, 916], radius=6, fill=(52, 32, 62), outline=(146, 114, 62), width=2)
    dh.rounded_rectangle([206, 782, 306, 916], radius=6, fill=104, outline=150, width=2)
    # Small painted envelope icons flanking the lock area
    for ex in (104, 408):
        ey = 848
        dc.rectangle([ex-42, ey-28, ex+42, ey+28], outline=(232, 204, 144), width=3)
        dc.line([ex-42, ey-28, ex, ey+6, ex+42, ey-28], fill=(232, 204, 144), width=3)
    # 4 corner rivets
    for rx, ry in [(34, 674), (478, 674), (34, 990), (478, 990)]:
        draw_screw(dc, dh, rx, ry, r=7, angle_deg=45)
    db_txt = Image.open(os.path.join(LAYERS, "dropbox_text.png")).convert('RGBA')
    col.alpha_composite(db_txt, (0, 640))

    # --- QUADRANT D: Complaint Form (D1), Wall Notice (D2), Ribbed Lamp Glass (D3) ---
    # D1: Complaint Form (x: 524..760, y: 524..830, size 236 x 306)
    f_n = tileable_fbm(306, 236, freqs=(12, 24, 48), seed=506)
    f_rgb = np.zeros((306, 236, 3), dtype=np.float32)
    f_rgb[:, :, 0] = 236 + (f_n - 0.5)*16
    f_rgb[:, :, 1] = 228 + (f_n - 0.5)*16
    f_rgb[:, :, 2] = 208 + (f_n - 0.5)*18
    col.paste(Image.fromarray(np.clip(f_rgb, 0, 255).astype(np.uint8)), (524, 524))
    h_img.paste(Image.fromarray(np.clip(128 + (f_n - 0.5)*8, 0, 255).astype(np.uint8)), (524, 524))
    # Header rules & writing lines & crimson circular rubber stamp
    dc.rectangle([532, 532, 752, 822], outline=(90, 74, 86), width=2)
    dc.line([536, 586, 748, 586], fill=(140, 44, 36), width=2)
    for ly in (616, 644, 672, 704, 728, 750):
        dc.line([586, ly, 744, ly], fill=(138, 130, 120), width=1)
    # Handwritten blue ink squiggles on the form!
    dc.line([594, 611, 616, 608, 636, 613, 662, 609, 684, 612], fill=(38, 66, 128), width=2)
    dc.line([592, 639, 622, 636, 650, 641, 690, 637, 718, 640], fill=(38, 66, 128), width=2)
    dc.line([596, 698, 640, 696, 678, 700, 720, 695], fill=(38, 66, 128), width=2)
    # Circular crimson rubber stamp at (524+176, 524+266) = (700, 790)
    dc.ellipse([668, 760, 732, 820], outline=(168, 36, 28), width=3)
    dc.ellipse([673, 765, 727, 815], outline=(168, 36, 28), width=1)
    form_txt = Image.open(os.path.join(LAYERS, "form_text.png")).convert('RGBA')
    col.alpha_composite(form_txt, (524, 524))

    # D2: Wall Notice Poster (x: 772..1012, y: 524..830, size 240 x 306)
    n_n = tileable_fbm(306, 240, freqs=(8, 16, 32), seed=606)
    n_rgb = np.zeros((306, 240, 3), dtype=np.float32)
    n_rgb[:, :, 0] = 240 + (n_n - 0.5)*18
    n_rgb[:, :, 1] = 228 + (n_n - 0.5)*18
    n_rgb[:, :, 2] = 196 + (n_n - 0.5)*20
    col.paste(Image.fromarray(np.clip(n_rgb, 0, 255).astype(np.uint8)), (772, 524))
    h_img.paste(Image.fromarray(np.clip(128 + (n_n - 0.5)*10, 0, 255).astype(np.uint8)), (772, 524))
    dc.rectangle([778, 530, 1006, 824], outline=(78, 42, 92), width=3)
    dc.rectangle([782, 534, 1002, 588], fill=(78, 42, 92))
    dc.rectangle([782, 776, 1002, 820], fill=(156, 46, 34))
    # Tiny cream masking tape corners
    for tx, ty in [(774, 526), (986, 526), (774, 808), (986, 808)]:
        dc.rectangle([tx, ty, tx+22, ty+18], fill=(224, 206, 162, 220))
        dh.rectangle([tx, ty, tx+22, ty+18], fill=165)
    notice_txt = Image.open(os.path.join(LAYERS, "notice_text.png")).convert('RGBA')
    col.alpha_composite(notice_txt, (772, 524))

    # D3: Ribbed Fresnel Glass Pattern (x: 524..1012, y: 842..1012)
    gw, gh = 488, 170
    xx_g = np.linspace(0, 24 * math.tau, gw)[None, :]
    yy_g = np.linspace(0, 6 * math.tau, gh)[:, None]
    rib = 0.5 + 0.36 * np.sin(xx_g) + 0.14 * np.sin(yy_g)
    g_rgb = np.zeros((gh, gw, 3), dtype=np.float32)
    g_rgb[:, :, 0] = 242 + (rib - 0.5)*28
    g_rgb[:, :, 1] = 114 + (rib - 0.5)*36
    g_rgb[:, :, 2] = 74  + (rib - 0.5)*24
    col.paste(Image.fromarray(np.clip(g_rgb, 0, 255).astype(np.uint8)), (524, 842))
    h_img.paste(Image.fromarray(np.clip(60 + rib * 155, 0, 255).astype(np.uint8)), (524, 842))

    # Slight blur on height to produce smooth beveled normal transitions
    h_smooth = h_img.filter(ImageFilter.GaussianBlur(radius=0.85))
    save_pair("HotlinePhone", col, np.array(h_smooth), normal_strength=2.6, tileable=False)


# ==============================================================================
# 2. HotlineEmblem_Color.png + HotlineEmblem_Normal.png (512 x 512)
# ==============================================================================
def build_hotline_emblem():
    W, H = 512, 512
    n = tileable_fbm(H, W, freqs=(6, 12, 24, 48), seed=706)
    base = np.zeros((H, W, 3), dtype=np.float32)
    base[:, :, 0] = 238 + (n - 0.5)*18
    base[:, :, 1] = 224 + (n - 0.5)*18
    base[:, :, 2] = 194 + (n - 0.5)*20
    col = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8)).convert('RGBA')
    h_img = Image.fromarray(np.clip(132 + (n - 0.5)*20, 0, 255).astype(np.uint8))
    dc = ImageDraw.Draw(col); dh = ImageDraw.Draw(h_img)

    # Outer dark cast-iron rim + weathered aubergine enamel double border
    dc.rounded_rectangle([8, 8, 504, 504], radius=22, outline=(52, 34, 62), width=10)
    dc.rounded_rectangle([24, 24, 488, 488], radius=14, outline=(74, 42, 90), width=6)
    dh.rounded_rectangle([8, 8, 504, 504], radius=22, outline=195, width=10)
    dh.rounded_rectangle([24, 24, 488, 488], radius=14, outline=175, width=6)

    # Iconic chunky retro telephone handset silhouette (clean unified shape, zero internal seams!)
    p_fill = (74, 38, 92)
    p_out  = (46, 22, 58)
    p_hi   = (108, 64, 130)
    # Draw outer outline silhouette first, then solid interior fill so ear/mouth bells join seamlessly
    for pad, c_col in [(5, p_out), (0, p_fill)]:
        dc.rounded_rectangle([146-pad, 72-pad, 206+pad, 318+pad], radius=26+pad, fill=c_col)
        dc.rounded_rectangle([168-pad, 72-pad, 272+pad, 134+pad], radius=24+pad, fill=c_col)
        dc.rounded_rectangle([168-pad, 256-pad, 272+pad, 318+pad], radius=24+pad, fill=c_col)
    # Clean inner handle curve + subtle specular sheen strip on left spine
    dc.rounded_rectangle([206, 134, 290, 256], radius=20, fill=(236, 222, 192))
    dc.rounded_rectangle([156, 90, 172, 300], radius=8, fill=p_hi)
    # Embossed normal height for handset icon
    dh.rounded_rectangle([146, 72, 206, 318], radius=26, fill=216)
    dh.rounded_rectangle([168, 72, 272, 134], radius=24, fill=216)
    dh.rounded_rectangle([168, 256, 272, 318], radius=24, fill=216)
    dh.rounded_rectangle([206, 134, 290, 256], radius=20, fill=132)

    # Three crisp crimson acoustic ringing arcs radiating to the right!
    for rr, w_arc in [(54, 10), (92, 10), (130, 9)]:
        dc.arc([246 - rr, 195 - rr, 246 + rr, 195 + rr], start=-46, end=46, fill=(176, 48, 36), width=w_arc)
        dh.arc([246 - rr, 195 - rr, 246 + rr, 195 + rr], start=-46, end=46, fill=192, width=w_arc)

    # Horizontal divider line above Bengali text
    dc.line([70, 344, 442, 344], fill=(166, 128, 72), width=4)
    dh.line([70, 344, 442, 344], fill=166, width=4)

    # 4 corner brass mounting bolts
    for rx, ry in [(48, 48), (464, 48), (48, 464), (464, 464)]:
        draw_screw(dc, dh, rx, ry, r=12, angle_deg=35)

    # Organic noise-masked perimeter patina/rust edge wear (no polka dots!)
    col_np = np.array(col, dtype=np.float32)
    yy_e = np.linspace(0, 1, H)[:, None]; xx_e = np.linspace(0, 1, W)[None, :]
    border_d = np.minimum(np.minimum(xx_e, 1-xx_e), np.minimum(yy_e, 1-yy_e))
    edge_wear = np.clip((0.055 - border_d) / 0.055, 0.0, 1.0) * np.clip((n - 0.38)*2.6, 0.0, 1.0)
    col_np[:, :, 0] = col_np[:, :, 0]*(1 - 0.55*edge_wear) + 110*(0.55*edge_wear)
    col_np[:, :, 1] = col_np[:, :, 1]*(1 - 0.55*edge_wear) + 68*(0.55*edge_wear)
    col_np[:, :, 2] = col_np[:, :, 2]*(1 - 0.55*edge_wear) + 46*(0.55*edge_wear)
    col = Image.fromarray(np.clip(col_np, 0, 255).astype(np.uint8), mode='RGBA')

    emb_txt = Image.open(os.path.join(LAYERS, "emblem_text.png")).convert('RGBA')
    col.alpha_composite(emb_txt, (0, 0))
    h_smooth = h_img.filter(ImageFilter.GaussianBlur(radius=1.0))
    save_pair("HotlineEmblem", col, np.array(h_smooth), normal_strength=2.4, tileable=False)


# ==============================================================================
# 3. ScrapRust_Color.png + ScrapRust_Normal.png (1024 x 1024, SEAMLESS TILEABLE)
# ==============================================================================
def build_scrap_rust():
    W, H = 1024, 1024
    macro = tileable_fbm(H, W, freqs=(4, 8, 16, 32), seed=871)
    mid   = tileable_fbm(H, W, freqs=(8, 16, 32, 64), seed=872)
    fine  = tileable_fbm(H, W, freqs=(32, 64, 128), seed=873)

    # Brushed galvanized mill-scale streaks along X
    streak = tileable_fbm(H, W, freqs=(4, 16, 48), seed=874)
    streak = np.roll(streak, 12, axis=1)*0.5 + streak*0.5

    # Rust mask: mottled monsoon rust blooming over dark blue-gray oxidized steel
    rust_field = np.clip((macro*0.62 + mid*0.38 - 0.42) * 3.1, 0.0, 1.0)
    deep_rust  = np.clip((macro*0.55 + fine*0.45 - 0.58) * 3.8, 0.0, 1.0)

    # Base oxidized steel color (cool slate-iron)
    steel_r = 78 + (streak - 0.5)*28 + (fine - 0.5)*14
    steel_g = 82 + (streak - 0.5)*26 + (fine - 0.5)*14
    steel_b = 86 + (streak - 0.5)*24 + (fine - 0.5)*14

    # Warm orange-ochre Bangladeshi monsoon rust
    rust_r = 148 + (mid - 0.5)*44 + (fine - 0.5)*18
    rust_g = 72  + (mid - 0.5)*26 + (fine - 0.5)*12
    rust_b = 38  + (mid - 0.5)*16 + (fine - 0.5)*8

    # Deep pitted oxide brown-red
    dark_r = 88  + (fine - 0.5)*16
    dark_g = 40  + (fine - 0.5)*10
    dark_b = 24  + (fine - 0.5)*8

    r = steel_r*(1-rust_field) + rust_r*rust_field
    g = steel_g*(1-rust_field) + rust_g*rust_field
    b = steel_b*(1-rust_field) + rust_b*rust_field

    r = r*(1-deep_rust*0.65) + dark_r*(deep_rust*0.65)
    g = g*(1-deep_rust*0.65) + dark_g*(deep_rust*0.65)
    b = b*(1-deep_rust*0.65) + dark_b*(deep_rust*0.65)

    # Subtle riveted sheet seam bands (every 512 px vertically)
    col = Image.fromarray(np.clip(np.stack([r, g, b], axis=-1), 0, 255).astype(np.uint8))
    h_arr = 140.0 + (streak - 0.5)*22.0 - rust_field*34.0 - deep_rust*42.0 + (fine - 0.5)*30.0
    h_img = Image.fromarray(np.clip(h_arr, 0, 255).astype(np.uint8))
    dc = ImageDraw.Draw(col); dh = ImageDraw.Draw(h_img)

    for sy in (256, 768):
        dc.line([0, sy, W, sy], fill=(42, 34, 30), width=3)
        dc.line([0, sy+3, W, sy+3], fill=(118, 108, 98), width=2)
        dh.line([0, sy, W, sy], fill=72, width=4)
        dh.line([0, sy+4, W, sy+4], fill=165, width=2)
        for rx in range(32, W, 64):
            dc.ellipse([rx-6, sy-16, rx+6, sy-4], fill=(108, 84, 68), outline=(48, 38, 32), width=1)
            dh.ellipse([rx-6, sy-16, rx+6, sy-4], fill=210)

    h_smooth = h_img.filter(ImageFilter.GaussianBlur(radius=0.9))
    save_pair("ScrapRust", col, np.array(h_smooth), normal_strength=2.8, tileable=True)


# ==============================================================================
# 4. ScrapBrass_Color.png + ScrapBrass_Normal.png (512 x 512, SEAMLESS TILEABLE)
# ==============================================================================
def build_scrap_brass():
    W, H = 512, 512
    macro = tileable_fbm(H, W, freqs=(4, 8, 16), seed=901)
    peen  = tileable_fbm(H, W, freqs=(16, 32, 48), seed=902)
    fine  = tileable_fbm(H, W, freqs=(32, 64), seed=903)
    # Subtle fine brushed brass grain + warm hand-hammered bazaar patina
    peen_n = tileable_fbm(H, W, freqs=(12, 24, 48), seed=902)
    fine_n = tileable_fbm(H, W, freqs=(48, 96), seed=903)
    yy = np.linspace(0, 128 * math.tau, H)[:, None]
    lathe = np.sin(yy) * 0.5 + 0.5

    tarnish = np.clip((macro - 0.42) * 2.1, 0.0, 1.0)
    r = (210 + (peen_n - 0.5)*26 + (lathe - 0.5)*4 + (fine_n - 0.5)*10)*(1-tarnish*0.36) + 124*(tarnish*0.36)
    g = (158 + (peen_n - 0.5)*22 + (lathe - 0.5)*3 + (fine_n - 0.5)*8 )*(1-tarnish*0.40) + 90*(tarnish*0.40)
    b = (70  + (peen_n - 0.5)*14 + (lathe - 0.5)*2 + (fine_n - 0.5)*6 )*(1-tarnish*0.44) + 46*(tarnish*0.44)

    col = Image.fromarray(np.clip(np.stack([r, g, b], axis=-1), 0, 255).astype(np.uint8))
    h_arr = 128.0 + (peen_n - 0.5)*42.0 + (lathe - 0.5)*6.0 + (fine_n - 0.5)*14.0
    h_smooth = Image.fromarray(np.clip(h_arr, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(radius=0.8))
    save_pair("ScrapBrass", col, np.array(h_smooth), normal_strength=2.0, tileable=True)

if __name__ == "__main__":
    build_hotline_phone()
    build_hotline_emblem()
    build_scrap_rust()
    build_scrap_brass()
    print("ALL_PS_TEXTURES_READY")
