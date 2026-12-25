Add-Type -AssemblyName System.Drawing

$tmpDir = "E:\0_CorruptionSimulator\RiverVillage\QA\tex_layers"
New-Item -ItemType Directory -Force -Path $tmpDir | Out-Null

function New-Canvas($W, $H) {
    $bmp = [Drawing.Bitmap]::new($W, $H, [Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'
    $g.TextRenderingHint = 'AntiAliasGridFit'
    $g.Clear([Drawing.Color]::Transparent)
    return @($bmp, $g)
}

function Draw-Centered($g, $text, $fontName, $size, $style, $hex, $cx, $cy, $maxW) {
    $b = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml("#$hex"))
    $sz = $size
    do {
        $f = [Drawing.Font]::new($fontName, $sz, $style, [Drawing.GraphicsUnit]::Pixel)
        $m = $g.MeasureString($text, $f)
        if ($m.Width -le $maxW) { break }
        $f.Dispose(); $sz -= 1
    } while ($sz -gt 8)
    $g.DrawString($text, $f, $b, [single]($cx - $m.Width / 2.0), [single]($cy - $m.Height / 2.0))
    $f.Dispose(); $b.Dispose()
}

function Draw-Left($g, $text, $fontName, $size, $style, $hex, $x, $y) {
    $b = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml("#$hex"))
    $f = [Drawing.Font]::new($fontName, $size, $style, [Drawing.GraphicsUnit]::Pixel)
    $g.DrawString($text, $f, $b, [single]$x, [single]$y)
    $f.Dispose(); $b.Dispose()
}

# 1) Phone Faceplate Text Overlay (512 x 640 transparent PNG)
$pair = New-Canvas 512 640; $bmp = $pair[0]; $g = $pair[1]

# Top instruction placard text (card rect x:46..466, y:34..186)
Draw-Centered $g 'দুর্নীতি অভিযোগ কেন্দ্র' 'Nirmala UI' 22 ([Drawing.FontStyle]::Bold) 'F4E7C8' 256 62 390
Draw-Centered $g 'হটলাইন ১০৬' 'Nirmala UI' 46 ([Drawing.FontStyle]::Bold) 'F8C846' 256 112 390
Draw-Centered $g 'ফ্রি কল  •  ২৪ ঘণ্টা  •  গোপনীয়' 'Nirmala UI' 18 ([Drawing.FontStyle]::Bold) 'E8D8B8' 256 158 396

# Coin/Token brass bar text (bar rect x:54..390, y:204..254)
Draw-Centered $g 'ফ্রি জরুরি কল  •  টোকেন স্লট' 'Nirmala UI' 14 ([Drawing.FontStyle]::Bold) '2A1E12' 222 215 316

# LED tiny label (LED at x:434, y:229)
Draw-Centered $g 'চালু' 'Nirmala UI' 13 ([Drawing.FontStyle]::Bold) '352820' 434 256 60

# 3x4 Keypad crisp labels: grid x0=102, y0=286, stepX=104, stepY=68, cellW=84, cellH=54
$keys = @(
    @('1','১',''),    @('2','২','ABC'), @('3','৩','DEF'),
    @('4','৪','GHI'), @('5','৫','JKL'), @('6','৬','MNO'),
    @('7','৭','PQRS'),@('8','৮','TUV'), @('9','৯','WXYZ'),
    @('*','★',''),    @('0','০','+'),   @('#','#','')
)
for ($row = 0; $row -lt 4; $row++) {
    for ($col = 0; $col -lt 3; $col++) {
        $idx = $row * 3 + $col
        $en = $keys[$idx][0]; $bn = $keys[$idx][1]; $sub = $keys[$idx][2]
        $kx = 102 + $col * 104
        $ky = 286 + $row * 68
        # Highlight 1, 0, 6 subtly in rich dark ink, others slate-ink
        $ink = '1D1B1A'
        if ($en -eq '*' -or $en -eq '#') {
            Draw-Centered $g $en 'Segoe UI' 32 ([Drawing.FontStyle]::Bold) $ink ($kx + 42) ($ky + 25) 56
        } else {
            Draw-Centered $g $en 'Segoe UI' 28 ([Drawing.FontStyle]::Bold) $ink ($kx + 26) ($ky + 23) 40
            Draw-Centered $g $bn 'Nirmala UI' 22 ([Drawing.FontStyle]::Bold) '4A2858' ($kx + 60) ($ky + 23) 34
        }
        if ($sub -ne '') {
            Draw-Centered $g $sub 'Segoe UI' 10 ([Drawing.FontStyle]::Bold) '4E4A46' ($kx + 42) ($ky + 44) 76
        }
    }
}

# Bottom service brass tag (rect x:96..416, y:578..614)
Draw-Centered $g 'দুদক হটলাইন  •  বুথ নং ১০৬-ক' 'Nirmala UI' 15 ([Drawing.FontStyle]::Bold) '281D10' 256 596 300

$bmp.Save("$tmpDir\phone_face_text.png", [Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()

# 2) Evidence Drop Box Front Stencil Text (512 x 384 transparent PNG)
$pair = New-Canvas 512 384; $bmp = $pair[0]; $g = $pair[1]
Draw-Centered $g 'গোপন প্রমাণ বাক্স' 'Nirmala UI' 36 ([Drawing.FontStyle]::Bold) 'F4E1B2' 256 68 440
Draw-Centered $g 'তথ্য  •  ছবি  •  অভিযোগপত্র' 'Nirmala UI' 20 ([Drawing.FontStyle]::Bold) 'E2C98A' 256 118 430
Draw-Centered $g 'নাম গোপন রাখা হবে' 'Nirmala UI' 19 ([Drawing.FontStyle]::Bold) 'DFC99A' 256 322 420
$bmp.Save("$tmpDir\dropbox_text.png", [Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()

# 3) Complaint Report Form Text (236 x 306 transparent PNG)
$pair = New-Canvas 236 306; $bmp = $pair[0]; $g = $pair[1]
Draw-Centered $g 'দুর্নীতি অভিযোগ ফর্ম' 'Nirmala UI' 19 ([Drawing.FontStyle]::Bold) '2E1B3A' 118 28 214
Draw-Centered $g 'হটলাইন ১০৬ — গোপনীয়' 'Nirmala UI' 12 ([Drawing.FontStyle]::Bold) '8F261E' 118 50 210
Draw-Left $g 'তারিখ:' 'Nirmala UI' 12 ([Drawing.FontStyle]::Bold) '2B2825' 18 76
Draw-Left $g 'স্থান:' 'Nirmala UI' 12 ([Drawing.FontStyle]::Bold) '2B2825' 18 104
Draw-Left $g 'অভিযুক্ত:' 'Nirmala UI' 12 ([Drawing.FontStyle]::Bold) '2B2825' 18 132
Draw-Left $g 'বিবরণ:' 'Nirmala UI' 12 ([Drawing.FontStyle]::Bold) '2B2825' 18 162
Draw-Left $g '☑ ঘুষ   ☐ কাজ ফাঁকি' 'Nirmala UI' 11 ([Drawing.FontStyle]::Bold) '34302C' 18 232
# Crimson stamp text inside stamp circle (center 176, 266)
Draw-Centered $g 'গোপনীয়' 'Nirmala UI' 12 ([Drawing.FontStyle]::Bold) 'A8241C' 176 264 58
Draw-Centered $g '১০৬' 'Nirmala UI' 11 ([Drawing.FontStyle]::Bold) 'A8241C' 176 280 42
$bmp.Save("$tmpDir\form_text.png", [Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()

# 4) Wall Notice Poster Text (240 x 306 transparent PNG)
$pair = New-Canvas 240 306; $bmp = $pair[0]; $g = $pair[1]
Draw-Centered $g 'জরুরি নির্দেশনা' 'Nirmala UI' 20 ([Drawing.FontStyle]::Bold) 'F8ECCF' 120 38 212
Draw-Centered $g 'হটলাইন ১০৬' 'Nirmala UI' 26 ([Drawing.FontStyle]::Bold) '4A245C' 120 82 210
Draw-Left $g '১. রিসিভার তুলুন' 'Nirmala UI' 15 ([Drawing.FontStyle]::Bold) '2A2320' 22 118
Draw-Left $g '২. ১০৬ ডায়াল করুন' 'Nirmala UI' 15 ([Drawing.FontStyle]::Bold) '2A2320' 22 152
Draw-Left $g '৩. স্পষ্ট তথ্য দিন' 'Nirmala UI' 15 ([Drawing.FontStyle]::Bold) '2A2320' 22 186
Draw-Left $g '৪. প্রমাণ বাক্সে রাখুন' 'Nirmala UI' 15 ([Drawing.FontStyle]::Bold) '2A2320' 22 220
Draw-Centered $g 'আপনার পরিচয় সুরক্ষিত' 'Nirmala UI' 13 ([Drawing.FontStyle]::Bold) 'F5E4C4' 120 272 212
$bmp.Save("$tmpDir\notice_text.png", [Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()

# 5) Exterior Emblem Plaque Text (512 x 512 transparent PNG)
$pair = New-Canvas 512 512; $bmp = $pair[0]; $g = $pair[1]
Draw-Centered $g 'হটলাইন' 'Nirmala UI' 44 ([Drawing.FontStyle]::Bold) '462456' 256 382 400
Draw-Centered $g '১০৬' 'Nirmala UI' 58 ([Drawing.FontStyle]::Bold) '9E2B1E' 256 440 360
$bmp.Save("$tmpDir\emblem_text.png", [Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()

Write-Host "TEXT_LAYERS_GENERATED_OK"
