Add-Type -AssemblyName System.Drawing
$dir = Join-Path $PSScriptRoot '../GodotKit/Roadside/Maps'
function InkBrush($c) { return [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml("#$c")) }
function PrintBlock($c,$x,$y,$w,$h) { $b=InkBrush $c; $g.FillRectangle($b,$x,$y,$w,$h); $b.Dispose() }
function PrintDisc($c,$x,$y,$w,$h) { $b=InkBrush $c; $g.FillEllipse($b,$x,$y,$w,$h); $b.Dispose() }
function PrintShape($c,$pts) { $b=InkBrush $c; $p=[Drawing.Point[]]@(); for($i=0;$i -lt $pts.Length;$i+=2){$p+=[Drawing.Point]::new($pts[$i],$pts[$i+1])};$g.FillPolygon($b,$p);$b.Dispose() }
function PrintBengali($c,$str,$size,$y) {
 $b=InkBrush $c
 do {
   $f=[Drawing.Font]::new('Nirmala UI',$size,[Drawing.FontStyle]::Bold,[Drawing.GraphicsUnit]::Pixel)
   $bounds=$g.MeasureString($str,$f)
   if($bounds.Width -lt 478){break}
   $f.Dispose();$size-=2
 } while ($size -gt 16)
 $g.DrawString($str,$f,$b,[single]((512-$bounds.Width)/2),[single]($y-$bounds.Height/2))
 $f.Dispose();$b.Dispose()
}
$paper='FFE6B1'
foreach($k in @('Regatta','Chai','Cup','Bridge')){
 $bmp=[Drawing.Bitmap]::new(512,704)
 $g=[Drawing.Graphics]::FromImage($bmp)
 $g.SmoothingMode='AntiAlias'
 $g.TextRenderingHint='AntiAliasGridFit'
 $dark='163D45';$red='BE3927'
 switch($k){
   'Regatta' {$top='নদীপাড় উৎসব'; $title='নৌকা বাইচ'; $detail='শুক্রবার • বিকেল ৪টা';$bottom='নদীর ঘাটে দেখা হবে'}
   'Chai' {$top='গরম গরম'; $title='দুধ চা';$detail='প্রতি কাপ ১০ টাকা';$bottom='সাথে আছে সিঙ্গারা';$dark='184638';$red='BA3924'}
   'Cup' {$top='গ্রাম যুব সংঘ';$title='ফুটবল কাপ';$detail='শনিবার • বিকেল ৩টা';$bottom='স্কুল মাঠে সবাই আসুন';$dark='203B5C';$red='B73832'}
   'Bridge' {$top='জনসাধারণের জন্য';$title='সেতু নির্মাণ';$detail='দরপত্র আহ্বান';$bottom='যোগাযোগ • পরিষদ অফিস';$dark='253B52';$red='9F3728'}
 }
 PrintBlock $paper 0 0 512 704
 PrintBlock $dark 10 10 492 684
 PrintBlock $paper 16 16 480 672
 PrintBlock $dark 24 24 464 68
 PrintBengali $paper $top 36 56
 PrintBengali $red $title 92 159
 PrintBlock $dark 24 224 464 275
 PrintDisc 'F3AD41' 151 241 210 211
 switch($k){
 'Regatta' {
    foreach($y in @(422,449,476)){foreach($x in @(50,181,312)){PrintShape '49A5A0' @($x,$y,($x+108),($y-6),($x+128),$y,($x+16),($y+6))}}
    PrintShape $red @(45,351,126,382,377,382,465,337,423,403,361,422,125,422,77,395)
    PrintBlock $paper 248 247 8 142
    PrintShape $paper @(241,254,107,363,241,352)
    PrintShape $red @(264,262,264,352,389,364)
 }
 'Chai' {
    PrintDisc $paper 311 318 98 92;PrintDisc $dark 330 335 59 56
    PrintShape $paper @(134,319,357,319,331,424,302,442,185,442,154,423)
    PrintDisc $red 136 306 219 35;PrintDisc '673723' 148 310 196 24
    PrintDisc $paper 100 440 300 26
    foreach($x in @(201,244,287)){PrintShape $paper @($x,302,($x-16),275,$x,247,($x-3),273,($x+11),291)}
    PrintBlock $red 158 383 174 9
 }
 'Cup' {
    PrintDisc $paper 158 252 196 196
    PrintShape $dark @(256,302,299,333,284,383,229,383,213,333)
    foreach($i in 0..4){
      $g.TranslateTransform(256,350);$g.RotateTransform(72*$i)
      PrintShape $dark @(-23,-94,23,-94,29,-83,0,-69,-29,-83)
      PrintBlock $dark -3 -72 6 31
      $g.ResetTransform()
    }
    PrintBlock $red 61 462 390 10
 }
 'Bridge' {
    foreach($x in @(104,364)){PrintBlock $paper $x 265 36 193}
    foreach($i in 0..6){
      $pen=[Drawing.Pen]::new([Drawing.ColorTranslator]::FromHtml('#FFE6B1'),4)
      $g.DrawLine($pen,122,270,(40+$i*34),392)
      $g.DrawLine($pen,382,270,(472-$i*34),392)
      $pen.Dispose()
    }
    PrintBlock $red 40 389 432 26
    foreach($i in 0..3){PrintBlock '59ABA7' (45+$i*111) 464 93 7}
 }
 }
 PrintBengali $dark $detail 52 552
 PrintBlock $red 24 603 464 75
 PrintBengali $paper $bottom 38 637
 $bmp.Save((Join-Path $dir "$k.png"),[Drawing.Imaging.ImageFormat]::Png)
 $g.Dispose();$bmp.Dispose()
}
