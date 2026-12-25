Add-Type -AssemblyName System.Drawing

function MakeSign($outName, $bgHex, $borderHex, $topBgHex, $topText, $mainHex, $mainText, $botBgHex, $botText, $seed) {
    $out1 = "E:\0_CorruptionSimulator\RiverVillage\Textures\$outName"
    $out2 = "E:\0_CorruptionSimulator\RiverVillage\GodotKit\Textures\$outName"
    $W = 512; $H = 320
    $bmp = [Drawing.Bitmap]::new($W, $H)
    $g = [Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'
    $g.TextRenderingHint = 'AntiAliasGridFit'

    function FillR($hex, $x, $y, $w, $h) {
        $b = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml("#$hex"))
        $g.FillRectangle($b, $x, $y, $w, $h); $b.Dispose()
    }
    function DrawBn($hex, $str, $pxSize, $cy, $maxW) {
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

    FillR $bgHex 0 0 $W $H
    FillR $borderHex 10 10 ($W - 20) ($H - 20)
    FillR $bgHex 18 18 ($W - 36) ($H - 36)
    FillR $topBgHex 26 26 ($W - 52) 52
    DrawBn 'F6E7C6' $topText 28 52 440
    DrawBn $mainHex $mainText 62 152 435
    FillR $botBgHex 26 232 ($W - 52) 54
    DrawBn 'F6E7C6' $botText 26 259 440

    $rng = [System.Random]::new($seed)
    for ($i = 0; $i -lt 180; $i++) {
        $sx = $rng.Next(0, $W); $sy = $rng.Next(0, $H); $sr = $rng.Next(1, 3)
        $sb = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb($rng.Next(12, 34), 85, 58, 36))
        $g.FillEllipse($sb, $sx, $sy, $sr, $sr); $sb.Dispose()
    }
    $bmp.Save($out1, [Drawing.Imaging.ImageFormat]::Png)
    $bmp.Save($out2, [Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
    Write-Host "Saved $outName"
}

# 1. HotlineSign.png (Deep aubergine-purple civic anti-corruption hotline booth board)
MakeSign 'HotlineSign.png' 'F1E2C4' '4A2C56' '4A2C56' 'দুর্নীতি অভিযোগ কেন্দ্র' '4A2C56' 'হটলাইন ১০৬' 'A83424' 'গোপন তথ্য  •  ছবি  •  রিপোর্ট' 6546

# 2. ScrapSign.png (Weathered rust-red & industrial slate Bangladeshi Bhangari / Scrap dealer board)
MakeSign 'ScrapSign.png' 'EEDB9E' '36322E' '8A3222' 'নদীপাড় ভাঙারি ও ওজন ঘর' '2B2826' 'ভাঙারি ঘর' '36322E' 'লোহা  •  রড  •  পাইপ কেনাবেচা' 8746
