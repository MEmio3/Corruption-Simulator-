import os
import numpy as np
from PIL import Image

SRC = r"E:\0_CorruptionSimulator\RiverVillage\QA\vespa_src\Vespa"
RV_TEX = r"E:\0_CorruptionSimulator\RiverVillage\Textures"
GD_TEX = r"E:\0_CorruptionSimulator\RiverVillage\GodotKit\Textures"

def save_both(img, fname):
    for d in (RV_TEX, GD_TEX):
        img.save(os.path.join(d, fname), optimize=True)
    print(f"Saved {fname} ({img.size}, {img.mode})")

# 1. Load 4K Base_Color, downsample cleanly to 1024x1024, surgically recolor bright neon-orange body paint ->
#    weathered vintage Bangladeshi muted river-teal / vintage Vespa seafoam enamel (fits River Village / Dawson Oaks vibe!)
col = np.array(Image.open(os.path.join(SRC, "Base_Color.png")).convert("RGB").resize((1024, 1024), Image.Resampling.LANCZOS), dtype=np.float32)
ao  = np.array(Image.open(os.path.join(SRC, "Ambient_Occlusion.png")).convert("L").resize((1024, 1024), Image.Resampling.LANCZOS), dtype=np.float32) / 255.0

R, G, B = col[:, :, 0], col[:, :, 1], col[:, :, 2]
# Compute HSV-like hue/sat mask specifically isolating the bright Vespa orange (R~226, G~87, B~47),
# while keeping ruby red taillight (G<40), dark brown leather seat (R<150), white chrome/badges, and black rubber UNTOUCHED!
mx = np.maximum(np.maximum(R, G), B)
mn = np.minimum(np.minimum(R, G), B)
sat = (mx - mn) / (mx + 1e-5)
# Smooth mask for orange paint: high R, R>G>B, moderate-high saturation, G/R in [0.22..0.62], brightness > 130
gr_ratio = G / (R + 1e-5)
br_ratio = B / (R + 1e-5)
is_orange = (
    np.clip((R - 145.0) / 30.0, 0.0, 1.0) *
    np.clip((sat - 0.38) / 0.18, 0.0, 1.0) *
    np.clip((gr_ratio - 0.22) / 0.10, 0.0, 1.0) *
    np.clip((0.68 - gr_ratio) / 0.12, 0.0, 1.0) *
    np.clip((0.46 - br_ratio) / 0.12, 0.0, 1.0)
)

# Target vintage Bangladeshi muted Vespa seafoam-teal (soft earthy retro tone, not neon!)
# Preserve subtle shading/luminance variation from original paint!
lum_ratio = np.clip(R / 226.0, 0.55, 1.15)
new_r = 66.0  * lum_ratio
new_g = 128.0 * lum_ratio
new_b = 120.0 * lum_ratio

# Subtle realistic dust/wear speckle modulation on paint so it belongs in Tea Lane / River Village
rng = np.random.default_rng(420)
wear = rng.normal(0.0, 3.0, (1024, 1024))
out_r = R * (1.0 - is_orange) + (new_r + wear) * is_orange
out_g = G * (1.0 - is_orange) + (new_g + wear) * is_orange
out_b = B * (1.0 - is_orange) + (new_b + wear) * is_orange

# Gentle crevice grounding from baked AO (16% subtle multiply — avoids baking harsh shadows!)
ao_mod = 0.84 + 0.16 * ao
out_rgb = np.stack([out_r * ao_mod, out_g * ao_mod, out_b * ao_mod], axis=-1)
save_both(Image.fromarray(np.clip(out_rgb, 0, 255).astype(np.uint8)), "VespaScooty_Color.png")

# 2. Normal map (already OpenGL +Y up — clean Lanczos 1024x1024!)
norm = Image.open(os.path.join(SRC, "Normal.png")).convert("RGB").resize((1024, 1024), Image.Resampling.LANCZOS)
save_both(norm, "VespaScooty_Normal.png")

# 3. glTF-native packed ORM / MR map (R=AO, G=Roughness, B=Metallic) — slightly lift paint roughness floor so it looks naturally lived-in!
rough = np.array(Image.open(os.path.join(SRC, "Roughness.png")).convert("L").resize((1024, 1024), Image.Resampling.LANCZOS), dtype=np.float32)
rough = np.clip(rough * 0.85 + 32.0, 45.0, 245.0).astype(np.uint8)
metal = np.array(Image.open(os.path.join(SRC, "Metallic.png")).convert("L").resize((1024, 1024), Image.Resampling.LANCZOS), dtype=np.uint8)
ao_u8 = np.clip(ao * 255.0, 0, 255).astype(np.uint8)
mr = Image.fromarray(np.stack([ao_u8, rough, metal], axis=-1))
save_both(mr, "VespaScooty_MR.png")

print("VESPA_TEXTURES_READY")
