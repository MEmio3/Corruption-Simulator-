import os
import numpy as np
from PIL import Image, ImageFilter

SRC = r"E:\0_CorruptionSimulator\RiverVillage\QA\payphone_src"
LAYERS = r"E:\0_CorruptionSimulator\RiverVillage\QA\tex_layers"
RV_TEX = r"E:\0_CorruptionSimulator\RiverVillage\Textures"
GD_TEX = r"E:\0_CorruptionSimulator\RiverVillage\GodotKit\Textures"

def save_both(img, fname):
    for d in (RV_TEX, GD_TEX):
        img.save(os.path.join(d, fname), optimize=True)
    print(f"Saved {fname} ({img.size}, {img.mode})")

# ==============================================================================
# 1. PayphoneBody_Color / Normal / MR (1024 x 1024)
#    Localize ONLY the Pokemon-GO sticker card & English note onto the 2048px
#    Substance Painter BaseColor before crisp Lanczos downsample to 1024x1024!
# ==============================================================================
body_col = Image.open(os.path.join(SRC, "model0_lp_Standardmaterial_BaseColor.png")).convert("RGBA")
# Upper Instruction Card rect on 2048x2048: x=1262..1438 (W=176), y=52..432 (H=380)
# Remember UV check: +U goes DOWN, +V (up in image) goes RIGHT -> rotate landscape card 90 deg CCW!
card = Image.open(os.path.join(LAYERS, "payphone_card_bn.png")).convert("RGBA")
# Subtle paper grime/aging blend so it sits seamlessly inside the weathered steel frame
rng = np.random.default_rng(106)
c_arr = np.array(card, dtype=np.float32)
grime = rng.normal(0, 6.0, (c_arr.shape[0], c_arr.shape[1], 1))
c_arr[:, :, :3] = np.clip(c_arr[:, :, :3] * 0.90 + grime, 0, 255)
card_aged = Image.fromarray(c_arr.astype(np.uint8), "RGBA").rotate(90, expand=True).resize((176, 380), Image.Resampling.LANCZOS)
body_col.paste(card_aged, (1262, 52))

# Small Note Sticker rect on 2048x2048: x=1070..1318 (W=248), y=594..760 (H=166) -> fully covers old English text!
note = Image.open(os.path.join(LAYERS, "payphone_note_bn.png")).convert("RGBA")
n_arr = np.array(note, dtype=np.float32)
grime2 = rng.normal(0, 7.0, (n_arr.shape[0], n_arr.shape[1], 1))
n_arr[:, :, :3] = np.clip(n_arr[:, :, :3] * 0.88 + grime2, 0, 255)
# Soft alpha vignette on note edges so weathered metallic border shows naturally!
yy = np.linspace(-1, 1, n_arr.shape[0])[:, None]
xx = np.linspace(-1, 1, n_arr.shape[1])[None, :]
mask = np.clip(1.0 - np.maximum(np.abs(xx) - 0.88, np.abs(yy) - 0.85) * 7.5, 0.0, 1.0)
n_arr[:, :, 3] = (mask * 250).astype(np.uint8)
note_aged = Image.fromarray(n_arr.astype(np.uint8), "RGBA").resize((248, 166), Image.Resampling.LANCZOS)
body_col.alpha_composite(note_aged, (1070, 594))

body_col_1k = body_col.convert("RGB").resize((1024, 1024), Image.Resampling.LANCZOS)
save_both(body_col_1k, "PayphoneBody_Color.png")

# Normal map (already OpenGL +Y up — flatten ONLY the two replaced sticker rects to neutral (128,128,255) so zero ghost embossing shows!)
body_norm = Image.open(os.path.join(SRC, "model0_lp_Standardmaterial_Normal.png")).convert("RGB")
bn_arr = np.array(body_norm, dtype=np.uint8)
# Upper instruction card rect (1262..1438, 52..432) -> smooth card surface
bn_arr[56:428, 1266:1434] = (128, 128, 255)
# Small note sticker rect (1070..1318, 594..760) -> smooth weathered sticker (eliminates old "call me please" normal embossing!)
bn_arr[598:756, 1074:1314] = (128, 128, 255)
body_norm_1k = Image.fromarray(bn_arr, "RGB").resize((1024, 1024), Image.Resampling.LANCZOS)
save_both(body_norm_1k, "PayphoneBody_Normal.png")

# Pack glTF-native MetallicRoughness (R=255 AO, G=Roughness, B=Metallic)
body_r = np.array(Image.open(os.path.join(SRC, "model0_lp_Standardmaterial_Roughness.png")).convert("L").resize((1024, 1024), Image.Resampling.LANCZOS))
body_m = np.array(Image.open(os.path.join(SRC, "model0_lp_Standardmaterial_Metallic.png")).convert("L").resize((1024, 1024), Image.Resampling.LANCZOS))
body_mr = Image.fromarray(np.stack([np.full_like(body_r, 255), body_r, body_m], axis=-1), "RGB")
save_both(body_mr, "PayphoneBody_MR.png")

# ==============================================================================
# 2. PayphoneHandset_Color / Normal / MR (1024 x 1024)
# ==============================================================================
hs_col = Image.open(os.path.join(SRC, "model0_lp_Standardmaterial1_BaseColor.png")).convert("RGB").resize((1024, 1024), Image.Resampling.LANCZOS)
# Gently lift super-dark charcoal Bakelite albedo slightly (+14 floor) so handset contours read crisply in booth shade!
h_arr = np.array(hs_col, dtype=np.float32)
h_arr = np.clip(h_arr * 0.94 + 14.0, 0, 255)
save_both(Image.fromarray(h_arr.astype(np.uint8), "RGB"), "PayphoneHandset_Color.png")

hs_norm = Image.open(os.path.join(SRC, "model0_lp_Standardmaterial1_Normal.png")).convert("RGB").resize((1024, 1024), Image.Resampling.LANCZOS)
save_both(hs_norm, "PayphoneHandset_Normal.png")

hs_r = np.array(Image.open(os.path.join(SRC, "model0_lp_Standardmaterial1_Roughness.png")).convert("L").resize((1024, 1024), Image.Resampling.LANCZOS))
hs_m = np.array(Image.open(os.path.join(SRC, "model0_lp_Standardmaterial1_Metallic.png")).convert("L").resize((1024, 1024), Image.Resampling.LANCZOS))
hs_mr = Image.fromarray(np.stack([np.full_like(hs_r, 255), hs_r, hs_m], axis=-1), "RGB")
save_both(hs_mr, "PayphoneHandset_MR.png")

print("PAYPHONE_PBR_PACK_COMPLETE")
