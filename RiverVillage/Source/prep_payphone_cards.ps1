Add-Type -AssemblyName System.Drawing

$tmp = "E:\0_CorruptionSimulator\RiverVillage\QA\tex_layers"
New-Item -ItemType Directory -Force -Path $tmp | Out-Null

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

# 1) Upper Hotline 106 Instruction Card (380 x 176 landscape -> rotated 90 deg CCW onto payphone UV!)
$W = 380; $H = 176
$bmp = [Drawing.Bitmap]::new($W, $H)
$g = [Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAliasGridFit'
$g.Clear([Drawing.ColorTranslator]::FromHtml('#EDE1C4'))
$bPurp = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#472557'))
$bRed  = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#9A2C22'))
$g.FillRectangle($bPurp, 8, 8, $W - 16, 42)
$g.FillRectangle($bRed,  8, $H - 40, $W - 16, 32)
$pBorder = [Drawing.Pen]::new([Drawing.ColorTranslator]::FromHtml('#3A2346'), 4)
$g.DrawRectangle($pBorder, 4, 4, $W - 8, $H - 8)
Draw-Centered $g 'দুর্নীতি অভিযোগ কেন্দ্র' 'Nirmala UI' 24 ([Drawing.FontStyle]::Bold) 'F6E8C8' 190 29 350
Draw-Centered $g 'হটলাইন ১০৬' 'Nirmala UI' 52 ([Drawing.FontStyle]::Bold) '3E1E4E' 190 92 350
Draw-Centered $g 'ফ্রি কল  •  ২৪ ঘণ্টা  •  গোপনীয়তা রক্ষিত' 'Nirmala UI' 18 ([Drawing.FontStyle]::Bold) 'F6E8C8' 190 152 355
$bPurp.Dispose(); $bRed.Dispose(); $pBorder.Dispose()
$bmp.Save("$tmp\payphone_card_bn.png", [Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()

# 2) Small Weathered Tip Note Sticker (224 x 162 upright -> replaces English "call me please" note!)
$W2 = 224; $H2 = 162
$bmp2 = [Drawing.Bitmap]::new($W2, $H2)
$g2 = [Drawing.Graphics]::FromImage($bmp2)
$g2.SmoothingMode = 'AntiAlias'; $g2.TextRenderingHint = 'AntiAliasGridFit'
$g2.Clear([Drawing.ColorTranslator]::FromHtml('#D8CCAF'))
$p2 = [Drawing.Pen]::new([Drawing.ColorTranslator]::FromHtml('#7D6E57'), 3)
$g2.DrawRectangle($p2, 4, 4, $W2 - 8, $H2 - 8)
Draw-Centered $g2 '১০৬ — ফ্রি কল' 'Nirmala UI' 28 ([Drawing.FontStyle]::Bold) '8F241C' 112 42 204
Draw-Centered $g2 'ঘুষ ও দুর্নীতির' 'Nirmala UI' 22 ([Drawing.FontStyle]::Bold) '282422' 112 86 204
Draw-Centered $g2 'গোপন তথ্য দিন!' 'Nirmala UI' 22 ([Drawing.FontStyle]::Bold) '282422' 112 124 204
$p2.Dispose()
$bmp2.Save("$tmp\payphone_note_bn.png", [Drawing.Imaging.ImageFormat]::Png)
$g2.Dispose(); $bmp2.Dispose()

Write-Host "PAYPHONE_BN_CARDS_OK"
