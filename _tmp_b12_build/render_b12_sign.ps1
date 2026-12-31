Add-Type -AssemblyName PresentationCore, PresentationFramework, WindowsBase

$outDir = "E:\0_correption_redo\godot_client\textures\buildings\secret_backroom_shed"
New-Item -ItemType Directory -Path $outDir -Force | Out-Null

$txt = [System.IO.File]::ReadAllText("E:\0_correption_redo\_tmp_b12_build\b12_texts.json", [System.Text.Encoding]::UTF8) | ConvertFrom-Json
$bnFont = [System.Windows.Media.FontFamily]::new("Nirmala UI")
$culture = [System.Globalization.CultureInfo]::GetCultureInfo("bn-BD")

function Make-Brush([string]$hex) {
    return [System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.ColorConverter]::ConvertFromString($hex))
}

$W = 512; $H = 384
$dv = [System.Windows.Media.DrawingVisual]::new()
$dc = $dv.RenderOpen()

# Weathered raw sawn timber plank background (warm dusty driftwood brown)
$bg = [System.Windows.Media.LinearGradientBrush]::new(
    [System.Windows.Media.ColorConverter]::ConvertFromString("#9E7D5A"),
    [System.Windows.Media.ColorConverter]::ConvertFromString("#7A5D3F"),
    90.0
)
$dc.DrawRectangle($bg, $null, [System.Windows.Rect]::new(0, 0, $W, $H))

# Rough horizontal wood plank grain streaks & central horizontal plank seam
$rng = [System.Random]::new(1201)
for ($i = 0; $i -lt 95; $i++) {
    $yy = $rng.Next(0, $H)
    $hh = $rng.Next(1, 5)
    $dark = ($rng.NextDouble() -lt 0.65)
    $c = if ($dark) { [System.Windows.Media.Color]::FromArgb([byte]$rng.Next(14, 38), 46, 30, 16) } else { [System.Windows.Media.Color]::FromArgb([byte]$rng.Next(10, 26), 210, 184, 148) }
    $dc.DrawRectangle([System.Windows.Media.SolidColorBrush]::new($c), $null, [System.Windows.Rect]::new(0, $yy, $W, $hh))
}
# Horizontal split between two rough planks
$dc.DrawRectangle((Make-Brush "#3E2918"), $null, [System.Windows.Rect]::new(0, 188, $W, 5))

# Subtle weathered edge vignette & 4 rusted nail heads
$edgePen = [System.Windows.Media.Pen]::new([System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromArgb(90, 42, 26, 14)), 14.0)
$dc.DrawRectangle($null, $edgePen, [System.Windows.Rect]::new(6, 6, $W - 12, $H - 12))
foreach ($np in @(@(34, 34), @(($W - 34), 34), @(34, ($H - 34)), @(($W - 34), ($H - 34)))) {
    $dc.DrawEllipse((Make-Brush "#3A271C"), $null, [System.Windows.Point]::new($np[0], $np[1]), 9, 9)
    $dc.DrawEllipse((Make-Brush "#6B4A36"), $null, [System.Windows.Point]::new($np[0] - 2, $np[1] - 2), 4, 4)
}

# Bold hand-painted dark charcoal-ink Bengali "প্রবেশ" / "নিষেধ"
$tf = [System.Windows.Media.Typeface]::new($bnFont, [System.Windows.FontStyles]::Normal, [System.Windows.FontWeights]::Bold, [System.Windows.FontStretches]::Normal)
$ft1 = [System.Windows.Media.FormattedText]::new($txt.line1, $culture, [System.Windows.FlowDirection]::LeftToRight, $tf, 118, (Make-Brush "#1D1510"), 1.0)
$ft1.MaxTextWidth = $W - 40
$ft1.TextAlignment = [System.Windows.TextAlignment]::Center
$dc.DrawText($ft1, [System.Windows.Point]::new(20, 32))

$ft2 = [System.Windows.Media.FormattedText]::new($txt.line2, $culture, [System.Windows.FlowDirection]::LeftToRight, $tf, 118, (Make-Brush "#1D1510"), 1.0)
$ft2.MaxTextWidth = $W - 40
$ft2.TextAlignment = [System.Windows.TextAlignment]::Center
$dc.DrawText($ft2, [System.Windows.Point]::new(20, 200))

$dc.Close()
$rtb = [System.Windows.Media.Imaging.RenderTargetBitmap]::new($W, $H, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
$rtb.Render($dv)
$enc = [System.Windows.Media.Imaging.PngBitmapEncoder]::new()
$enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($rtb))
$fs = [System.IO.File]::Open("$outDir\b12_sign_no_entry_albedo.png", [System.IO.FileMode]::Create)
try { $enc.Save($fs) } finally { $fs.Dispose() }
Write-Host "B12_SIGN_RENDERED=TRUE"
