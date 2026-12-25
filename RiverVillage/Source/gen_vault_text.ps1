Add-Type -AssemblyName System.Drawing

$tmp = "E:\0_CorruptionSimulator\RiverVillage\QA\tex_layers"
New-Item -ItemType Directory -Force -Path $tmp | Out-Null

function Draw-C($g, $txt, $font, $sz, $hex, $cx, $cy, $maxW) {
    $b = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml("#$hex"))
    $s = $sz
    do {
        $f = [Drawing.Font]::new($font, $s, [Drawing.FontStyle]::Bold, [Drawing.GraphicsUnit]::Pixel)
        $m = $g.MeasureString($txt, $f)
        if ($m.Width -le $maxW) { break }
        $f.Dispose(); $s -= 1
    } while ($s -gt 8)
    $g.DrawString($txt, $f, $b, [single]($cx - $m.Width / 2.0), [single]($cy - $m.Height / 2.0))
    $f.Dispose(); $b.Dispose()
}
function New-Trans($W, $H) {
    $bmp = [Drawing.Bitmap]::new($W, $H, [Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAliasGridFit'
    $g.Clear([Drawing.Color]::Transparent)
    return @($bmp, $g)
}

# 1. VaultSign.png (512 x 320) -> RiverVillage/Textures & GodotKit/Textures
$W = 512; $H = 320
$bmp = [Drawing.Bitmap]::new($W, $H); $g = [Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAliasGridFit'
function FillR($hex, $x, $y, $w, $h) { $b = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml("#$hex")); $g.FillRectangle($b, $x, $y, $w, $h); $b.Dispose() }
FillR 'EAE0C6' 0 0 $W $H
FillR '263B38' 10 10 ($W-20) ($H-20)
FillR 'EAE0C6' 18 18 ($W-36) ($H-36)
FillR '263B38' 26 26 ($W-52) 52
Draw-C $g 'গোপন তহবিল ও সিন্দুক ঘর' 'Nirmala UI' 26 'F5DE96' 256 52 440
Draw-C $g 'গোপন ভল্ট' 'Nirmala UI' 62 '233532' 256 152 430
FillR '8A5A1E' 26 232 ($W-52) 54
Draw-C $g 'নগদ জমা  •  নম্বর লক  •  সুরক্ষিত' 'Nirmala UI' 24 'F8ECCF' 256 259 440
$rng = [System.Random]::new(2002)
for ($i=0; $i -lt 150; $i++) {
    $sb = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb($rng.Next(10,28), 75, 58, 38))
    $g.FillEllipse($sb, $rng.Next(0,$W), $rng.Next(0,$H), $rng.Next(1,3), $rng.Next(1,3)); $sb.Dispose()
}
$bmp.Save("E:\0_CorruptionSimulator\RiverVillage\Textures\VaultSign.png", [Drawing.Imaging.ImageFormat]::Png)
$bmp.Save("E:\0_CorruptionSimulator\RiverVillage\GodotKit\Textures\VaultSign.png", [Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()
Write-Host "Saved VaultSign.png"

# 2. Safe Door Brass Plaque & Dial Numbers (512 x 512)
$p = New-Trans 512 512; $bmp = $p[0]; $g = $p[1]
Draw-C $g 'নদীপাড় সিন্দুক কোং' 'Nirmala UI' 24 '261A0C' 256 64 340
Draw-C $g 'গোপন লকার  •  ১৮৯৮' 'Nirmala UI' 16 '3A2814' 256 92 320
# Dial numbers around circle (center 256, 286, r=128)
$nums = @('0','10','20','30','40','50','60','70','80','90')
for ($i=0; $i -lt 10; $i++) {
    $ang = ($i * 36.0 - 90.0) * [Math]::PI / 180.0
    $nx = 256.0 + [Math]::Cos($ang) * 116.0
    $ny = 286.0 + [Math]::Sin($ang) * 116.0
    Draw-C $g $nums[$i] 'Segoe UI' 18 'F6E7C2' $nx $ny 36
}
$bmp.Save("$tmp\vault_door_text.png", [Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $bmp.Dispose()

# 3. Cash Flap Front & 1000-Taka Banknote Text (512 x 512)
$p = New-Trans 512 512; $bmp = $p[0]; $g = $p[1]
Draw-C $g 'টাকা জমা স্লট' 'Nirmala UI' 36 'F6DF98' 256 76 420
Draw-C $g 'নগদ বান্ডিল এখানে দিন' 'Nirmala UI' 22 'E4CC88' 256 128 420
Draw-C $g '▼ নিচে টানুন ▼' 'Nirmala UI' 20 'F5C45A' 256 196 360
# 1000-Taka banknote lower half (y=270..495)
Draw-C $g 'বাংলাদেশ ব্যাংক' 'Nirmala UI' 22 '521B2E' 256 312 360
Draw-C $g '১০০০ টাকা' 'Nirmala UI' 44 '6A1C36' 256 382 340
Draw-C $g 'এক হাজার টাকা' 'Nirmala UI' 18 '462430' 256 446 340
$bmp.Save("$tmp\vault_flap_text.png", [Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $bmp.Dispose()

# 4. Four Removable Team Plates V1..V4 (512 x 512 -> 2x2 grid of 256 x 256 plates!)
$p = New-Trans 512 512; $bmp = $p[0]; $g = $p[1]
$plates = @(
    @('ভল্ট ০১', 'দল ক', 128, 128),
    @('ভল্ট ০২', 'দল খ', 384, 128),
    @('ভল্ট ০৩', 'দল গ', 128, 384),
    @('ভল্ট ০৪', 'দল ঘ', 384, 384)
)
foreach ($pl in $plates) {
    Draw-C $g $pl[0] 'Nirmala UI' 42 'F8E4A4' $pl[2] ($pl[3] - 28) 210
    Draw-C $g $pl[1] 'Nirmala UI' 34 'F4ECD4' $pl[2] ($pl[3] + 34) 200
}
$bmp.Save("$tmp\vault_plates_text.png", [Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $bmp.Dispose()

# 5. Vault Warning Notice (512 x 512)
$p = New-Trans 512 512; $bmp = $p[0]; $g = $p[1]
Draw-C $g 'সতর্কতা — গোপন ভল্ট' 'Nirmala UI' 32 'F8ECD0' 256 76 420
Draw-C $g '১. নম্বর চাকা ঘোরান' 'Nirmala UI' 26 '24201E' 256 172 410
Draw-C $g '২. স্লট খুলে টাকা দিন' 'Nirmala UI' 26 '24201E' 256 232 410
Draw-C $g '৩. পাশের দরজায় বের হন' 'Nirmala UI' 26 '24201E' 256 292 410
Draw-C $g 'গোপনীয়তা রক্ষা করুন' 'Nirmala UI' 24 'F5E4BE' 256 420 410
$bmp.Save("$tmp\vault_warn_text.png", [Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $bmp.Dispose()

Write-Host "VAULT_TEXT_LAYERS_OK"
