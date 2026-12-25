Add-Type -AssemblyName System.Drawing
$out1 = "E:\0_CorruptionSimulator\RiverVillage\Textures\YardSign.png"
$out2 = "E:\0_CorruptionSimulator\RiverVillage\GodotKit\Textures\YardSign.png"

$W = 512; $H = 320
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

FillRect 'F2DDB4' 0 0 $W $H
FillRect '203B5C' 10 10 ($W - 20) ($H - 20)
FillRect 'F2DDB4' 18 18 ($W - 36) ($H - 36)

FillRect '203B5C' 26 26 ($W - 52) 52
DrawCenteredBn 'F6E5BE' 'দরপত্র নমুনা' 30 52 440

DrawCenteredBn 'A83424' 'পরীক্ষা মাঠ' 64 152 430

FillRect 'A83424' 26 232 ($W - 52) 54
DrawCenteredBn 'F6E5BE' 'রড  •  সিমেন্ট  •  যাচাই' 28 259 440

$rng = [System.Random]::new(371)
for ($i = 0; $i -lt 160; $i++) {
    $sx = $rng.Next(0, $W); $sy = $rng.Next(0, $H); $sr = $rng.Next(1, 3)
    $sb = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb($rng.Next(14, 34), 90, 60, 38))
    $g.FillEllipse($sb, $sx, $sy, $sr, $sr); $sb.Dispose()
}

$bmp.Save($out1, [Drawing.Imaging.ImageFormat]::Png)
$bmp.Save($out2, [Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()
Write-Host "Saved YardSign.png!"
