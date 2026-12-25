Add-Type -AssemblyName System.Drawing

$tmp = "E:\0_CorruptionSimulator\RiverVillage\QA\tex_layers"
New-Item -ItemType Directory -Force -Path $tmp | Out-Null

function Make-Sign($outName, $bgHex, $borderHex, $topBgHex, $topText, $mainHex, $mainText, $botBgHex, $botText, $seed) {
    $out1 = "E:\0_CorruptionSimulator\RiverVillage\Textures\$outName"
    $out2 = "E:\0_CorruptionSimulator\RiverVillage\GodotKit\Textures\$outName"
    $W = 512; $H = 320
    $bmp = [Drawing.Bitmap]::new($W, $H)
    $g = [Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAliasGridFit'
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
    DrawBn 'F6E8C8' $topText 27 52 440
    DrawBn $mainHex $mainText 58 152 435
    FillR $botBgHex 26 232 ($W - 52) 54
    DrawBn 'F6E8C8' $botText 25 259 440
    $rng = [System.Random]::new($seed)
    for ($i = 0; $i -lt 160; $i++) {
        $sx = $rng.Next(0, $W); $sy = $rng.Next(0, $H); $sr = $rng.Next(1, 3)
        $sb = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb($rng.Next(10, 30), 80, 56, 36))
        $g.FillEllipse($sb, $sx, $sy, $sr, $sr); $sb.Dispose()
    }
    $bmp.Save($out1, [Drawing.Imaging.ImageFormat]::Png)
    $bmp.Save($out2, [Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
    Write-Host "Saved $outName"
}

function New-Trans($W, $H) {
    $bmp = [Drawing.Bitmap]::new($W, $H, [Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAliasGridFit'
    $g.Clear([Drawing.Color]::Transparent)
    return @($bmp, $g)
}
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
function Draw-L($g, $txt, $font, $sz, $hex, $x, $y) {
    $b = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml("#$hex"))
    $f = [Drawing.Font]::new($font, $sz, [Drawing.FontStyle]::Bold, [Drawing.GraphicsUnit]::Pixel)
    $g.DrawString($txt, $f, $b, [single]$x, [single]$y)
    $f.Dispose(); $b.Dispose()
}

# 1. Signboards
Make-Sign 'HearingSign.png'  'F2E4C8' '1E4448' '1E4448' 'নদীপাড় ইউনিয়ন পরিষদ' '5C1E22' 'গণশুনানি কক্ষ' '7D2522' 'সাক্ষ্য  •  অভিযোগ  •  প্রকাশ্য রায়' 8414
Make-Sign 'AuditVIPSign.png' 'ECE1C5' '25354B' '25354B' 'অডিট দপ্তর ও ভিআইপি গ্যারেজ' '202B3A' 'অডিট ও ভিআইপি' '8E2D24' 'ফাইল যাচাই  •  গ্যারেজ  •  হাজতখানা' 8475

# 2. C4 Hearing Banner Text (512 x 512)
$p = New-Trans 512 512; $bmp = $p[0]; $g = $p[1]
Draw-C $g 'নদীপাড় গণশুনানি মঞ্চ' 'Nirmala UI' 32 'F4D78B' 256 78 420
Draw-C $g 'সত্য ও ন্যায় বিচার' 'Nirmala UI' 36 'F8E7BC' 256 392 410
Draw-C $g 'বিচার ও তদন্ত কমিশন' 'Nirmala UI' 22 'E4C276' 256 440 400
$bmp.Save("$tmp\c4_banner_text.png", [Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $bmp.Dispose()

# 3. C4 Complaint Box Text (512 x 512)
$p = New-Trans 512 512; $bmp = $p[0]; $g = $p[1]
Draw-C $g 'গণঅভিযোগ বাক্স' 'Nirmala UI' 38 'F6DF9F' 256 82 430
Draw-C $g 'সাক্ষ্য  •  নথি  •  আবেদন' 'Nirmala UI' 22 'E5CA88' 256 136 420
Draw-C $g 'শুনানি কক্ষ — নং ০৪' 'Nirmala UI' 22 'DFC896' 256 430 420
$bmp.Save("$tmp\c4_box_text.png", [Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $bmp.Dispose()

# 4. C4 Magistrate Bench Brass Plate Text (512 x 512)
$p = New-Trans 512 512; $bmp = $p[0]; $g = $p[1]
Draw-C $g 'প্রধান বিচারক ও শুনানি মঞ্চ' 'Nirmala UI' 26 '2A1C0E' 256 106 390
$bmp.Save("$tmp\c4_bench_text.png", [Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $bmp.Dispose()

# 5. C4 Court Cause List Notice Text (512 x 512)
$p = New-Trans 512 512; $bmp = $p[0]; $g = $p[1]
Draw-C $g 'আজকের গণশুনানি তালিকা' 'Nirmala UI' 30 'F8ECD0' 256 64 430
Draw-C $g 'নদীপাড় বিচার কক্ষ — ০৪' 'Nirmala UI' 21 '6E2220' 256 130 410
Draw-L $g '১. নদীপাড় সেতু নির্মাণ দুর্নীতি' 'Nirmala UI' 23 '24201E' 48 168
Draw-L $g '২. রডের বদলে বাঁশ সরবরাহ মামলা' 'Nirmala UI' 23 '24201E' 48 218
Draw-L $g '৩. দরপত্র ঘুষ ও ভুয়া ভাউচার' 'Nirmala UI' 23 '24201E' 48 268
Draw-L $g '৪. ভাঙারি ঘরে সরকারি রড বিক্রি' 'Nirmala UI' 23 '24201E' 48 318
Draw-C $g 'সকল নাগরিকের প্রবেশ উন্মুক্ত' 'Nirmala UI' 22 'F6E7C8' 256 436 420
$bmp.Save("$tmp\c4_notice_text.png", [Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $bmp.Dispose()

# 6. M4 Scooter License Plate (256 x 128) — classic Bangladeshi satirical 0420 plate!
$p = New-Trans 256 128; $bmp = $p[0]; $g = $p[1]
Draw-C $g 'ঢাকা মেট্রো-হ' 'Nirmala UI' 34 '142218' 128 38 228
Draw-C $g '১০-০৪২০' 'Nirmala UI' 44 '142218' 128 88 228
$bmp.Save("$tmp\m4_plate_text.png", [Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $bmp.Dispose()

# 7. M4 VIP Cell Plaque (512 x 256)
$p = New-Trans 512 256; $bmp = $p[0]; $g = $p[1]
Draw-C $g 'ভিআইপি হাজতখানা' 'Nirmala UI' 44 'F5D98E' 256 76 440
Draw-C $g 'কক্ষ নং ০১  •  বিশেষ বন্দী' 'Nirmala UI' 24 'F2E6C8' 256 144 430
Draw-C $g 'টেলিফোন ব্যবহার অনুমোদিত' 'Nirmala UI' 20 'E6B87A' 256 198 430
$bmp.Save("$tmp\m4_vip_plaque_text.png", [Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $bmp.Dispose()

# 8. M4 Audit Board / Red-Flagged File Text (512 x 512)
$p = New-Trans 512 512; $bmp = $p[0]; $g = $p[1]
Draw-C $g 'জরুরি অডিট তদন্ত বোর্ড' 'Nirmala UI' 30 'F8ECD0' 256 62 430
Draw-L $g '• বাজেট ঘাটতি: ১২ লক্ষ টাকা' 'Nirmala UI' 22 '242220' 44 128
Draw-L $g '• রড হিসাব: ৬০% নিখোঁজ!' 'Nirmala UI' 22 '8E221A' 44 174
Draw-L $g '• ভিআইপি স্কুটার: জব্দ তালিকা' 'Nirmala UI' 22 '242220' 44 220
Draw-L $g '• সিলগালা ও শুনানি সুপারিশ' 'Nirmala UI' 22 '242220' 44 266
Draw-C $g 'অডিট ফাইল' 'Nirmala UI' 24 '2E1E14' 140 374 180
Draw-C $g 'নং-৪২০' 'Nirmala UI' 28 '9A221A' 140 416 180
Draw-C $g 'সিলগালা' 'Nirmala UI' 24 'A8221A' 372 396 140
$bmp.Save("$tmp\m4_audit_text.png", [Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $bmp.Dispose()

Write-Host "C4M4_TEXT_LAYERS_OK"
