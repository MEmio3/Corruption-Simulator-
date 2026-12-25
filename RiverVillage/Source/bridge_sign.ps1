Add-Type -AssemblyName System.Drawing

# 1. BridgeSign.png (512x320 Bangladeshi public-works bridge project plaque)
$out1 = "E:\0_CorruptionSimulator\RiverVillage\Textures\BridgeSign.png"
$out2 = "E:\0_CorruptionSimulator\RiverVillage\GodotKit\Textures\BridgeSign.png"

$W = 512; $H = 320
$bmp = [Drawing.Bitmap]::new($W, $H)
$g = [Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'
$g.TextRenderingHint = 'AntiAliasGridFit'

function FillRect($gg, $hex, $x, $y, $w, $h) {
    $b = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml("#$hex"))
    $gg.FillRectangle($b, $x, $y, $w, $h)
    $b.Dispose()
}
function DrawCenteredBn($gg, $hex, $str, $pxSize, $cy, $maxW, $totW) {
    $b = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml("#$hex"))
    $sz = $pxSize
    do {
        $f = [Drawing.Font]::new('Nirmala UI', $sz, [Drawing.FontStyle]::Bold, [Drawing.GraphicsUnit]::Pixel)
        $bounds = $gg.MeasureString($str, $f)
        if ($bounds.Width -lt $maxW) { break }
        $f.Dispose(); $sz -= 2
    } while ($sz -gt 14)
    $gg.DrawString($str, $f, $b, [single](($totW - $bounds.Width) / 2.0), [single]($cy - $bounds.Height / 2.0))
    $f.Dispose(); $b.Dispose()
}

FillRect $g 'F0DDB6' 0 0 $W $H
FillRect $g '194C4E' 10 10 ($W - 20) ($H - 20)
FillRect $g 'F0DDB6' 18 18 ($W - 36) ($H - 36)

FillRect $g '194C4E' 26 26 ($W - 52) 52
DrawCenteredBn $g 'F6E6C2' 'সেতু নির্মাণ প্রকল্প' 28 52 440 $W

DrawCenteredBn $g '9E2F20' 'নদীপাড় সেতু' 64 152 430 $W

FillRect $g '9E2F20' 26 232 ($W - 52) 54
DrawCenteredBn $g 'F6E6C2' 'যাচাই  •  সিল  •  উদ্বোধন' 27 259 440 $W

$rng = [System.Random]::new(4832)
for ($i = 0; $i -lt 180; $i++) {
    $sx = $rng.Next(0, $W); $sy = $rng.Next(0, $H); $sr = $rng.Next(1, 3)
    $sb = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb($rng.Next(12, 34), 85, 58, 36))
    $g.FillEllipse($sb, $sx, $sy, $sr, $sr); $sb.Dispose()
}
$bmp.Save($out1, [Drawing.Imaging.ImageFormat]::Png)
$bmp.Save($out2, [Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()

# 2. HazardStripe.png (512x128 tileable weathered red & warm-cream diagonal stripes)
$h1 = "E:\0_CorruptionSimulator\RiverVillage\Textures\HazardStripe.png"
$h2 = "E:\0_CorruptionSimulator\RiverVillage\GodotKit\Textures\HazardStripe.png"
$HW = 512; $HH = 128
$hbmp = [Drawing.Bitmap]::new($HW, $HH)
$hg = [Drawing.Graphics]::FromImage($hbmp)
$hg.SmoothingMode = 'AntiAlias'

FillRect $hg 'EDE0C2' 0 0 $HW $HH
$redBrush = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#B03526'))
# Diagonal 45-degree stripes repeating cleanly every 128 px along X
for ($x = -128; $x -lt ($HW + 128); $x += 128) {
    $pts = @(
        [Drawing.Point]::new($x, $HH),
        [Drawing.Point]::new($x + 64, $HH),
        [Drawing.Point]::new($x + 64 + $HH, 0),
        [Drawing.Point]::new($x + $HH, 0)
    )
    $hg.FillPolygon($redBrush, $pts)
}
$redBrush.Dispose()

# Subtle weathered dust speckles so hazard bars match TeaLaneRoadside
for ($i = 0; $i -lt 320; $i++) {
    $sx = $rng.Next(0, $HW); $sy = $rng.Next(0, $HH); $sr = $rng.Next(1, 4)
    $sb = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb($rng.Next(10, 32), 78, 56, 38))
    $hg.FillEllipse($sb, $sx, $sy, $sr, $sr); $sb.Dispose()
}
$hbmp.Save($h1, [Drawing.Imaging.ImageFormat]::Png)
$hbmp.Save($h2, [Drawing.Imaging.ImageFormat]::Png)
$hg.Dispose(); $hbmp.Dispose()
Write-Host "Saved BridgeSign.png and HazardStripe.png!"
