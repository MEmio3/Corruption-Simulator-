Add-Type -AssemblyName System.Drawing
$out1 = "E:\0_CorruptionSimulator\RiverVillage\Textures\DepotSign.png"
$out2 = "E:\0_CorruptionSimulator\RiverVillage\GodotKit\Textures\DepotSign.png"

$W = 1024; $H = 256
$bmp = [Drawing.Bitmap]::new($W, $H)
$g = [Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'
$g.TextRenderingHint = 'AntiAliasGridFit'

function FillRect($hex, $x, $y, $w, $h) {
    $b = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml("#$hex"))
    $g.FillRectangle($b, $x, $y, $w, $h)
    $b.Dispose()
}
function DrawCenteredBn($hex, $str, $pxSize, $cy, $maxW) {
    $b = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml("#$hex"))
    $sz = $pxSize
    do {
        $f = [Drawing.Font]::new('Nirmala UI', $sz, [Drawing.FontStyle]::Bold, [Drawing.GraphicsUnit]::Pixel)
        $bounds = $g.MeasureString($str, $f)
        if ($bounds.Width -lt $maxW) { break }
        $f.Dispose(); $sz -= 2
    } while ($sz -gt 14)
    $g.DrawString($str, $f, $b, [single](($W - $bounds.Width) / 2.0), [single]($cy - $bounds.Height / 2.0))
    $f.Dispose(); $b.Dispose()
}

# Weathered cream enamel & deep teal/oxblood Bengali print palette matching Notices.png
FillRect 'F2DDB4' 0 0 $W $H
FillRect '1C434A' 10 10 ($W - 20) ($H - 20)
FillRect 'F2DDB4' 18 18 ($W - 36) ($H - 36)

# Top dark teal header strip
FillRect '1C434A' 26 24 ($W - 52) 40
DrawCenteredBn 'F6E5BE' 'নদীপাড় সরবরাহ কেন্দ্র' 26 44 920

# Subtle ochre accent diamond markers on left & right of main title
$ochre = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml("#D8932B"))
foreach ($cx in @(82, ($W - 82))) {
    $pts = [Drawing.Point[]]@(
        [Drawing.Point]::new($cx, 114),
        [Drawing.Point]::new($cx + 22, 134),
        [Drawing.Point]::new($cx, 154),
        [Drawing.Point]::new($cx - 22, 134)
    )
    $g.FillPolygon($ochre, $pts)
}
$ochre.Dispose()

# Main oxblood bold Bengali title
DrawCenteredBn 'A83424' 'নির্মাণ ডিপো' 74 130 780

# Bottom dark oxblood ribbon with stock categories
FillRect 'A83424' 26 192 ($W - 52) 40
DrawCenteredBn 'F6E5BE' 'রড  •  সিমেন্ট  •  ইট  •  বালি' 26 212 920

# Subtle painterly aging speckle & edge wear (NO directional lighting!)
$rng = [System.Random]::new(370)
for ($i = 0; $i -lt 320; $i++) {
    $sx = $rng.Next(0, $W)
    $sy = $rng.Next(0, $H)
    $sr = $rng.Next(1, 4)
    $alpha = $rng.Next(14, 38)
    $col = if ($i % 2 -eq 0) { [Drawing.Color]::FromArgb($alpha, 95, 62, 38) } else { [Drawing.Color]::FromArgb($alpha, 235, 220, 185) }
    $sb = [Drawing.SolidBrush]::new($col)
    $g.FillEllipse($sb, $sx, $sy, $sr, $sr)
    $sb.Dispose()
}

$bmp.Save($out1, [Drawing.Imaging.ImageFormat]::Png)
$bmp.Save($out2, [Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()
Write-Host "Saved DepotSign.png to Textures & GodotKit/Textures!"

