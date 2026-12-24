Add-Type -AssemblyName System.Drawing
$ErrorActionPreference='Stop'
$src=Join-Path (Get-Location) 'data\bonds';$q=Import-Csv "$src\spending_quartiles.csv";$period=Import-Csv "$src\same_period_hedging.csv";$summary=Import-Csv "$src\hedging_summary.csv"|Where period -eq all;$bins=Import-Csv "$src\bond_count_hedging.csv"
$W=1800;$H=1200;$bmp=[System.Drawing.Bitmap]::new($W,$H);$bmp.SetResolution(300,300);$g=[System.Drawing.Graphics]::FromImage($bmp);$g.Clear([Drawing.Color]::White);$g.SmoothingMode=[Drawing.Drawing2D.SmoothingMode]::AntiAlias;$g.TextRenderingHint=[Drawing.Text.TextRenderingHint]::AntiAliasGridFit
function Brush($c){[Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml($c))}
$ink=Brush '#111111';$muted=Brush '#252525';$blue=Brush '#276B9A';$teal=Brush '#CE7C34';$pale=Brush '#CE7C34';$grid=[Drawing.Pen]::new([Drawing.ColorTranslator]::FromHtml('#E8E8E8'),2);$axis=[Drawing.Pen]::new([Drawing.ColorTranslator]::FromHtml('#111111'),2)
$font=[Drawing.Font]::new('Times New Roman',31,[Drawing.FontStyle]::Regular,[Drawing.GraphicsUnit]::Pixel);$small=[Drawing.Font]::new('Times New Roman',27,[Drawing.FontStyle]::Regular,[Drawing.GraphicsUnit]::Pixel);$bold=[Drawing.Font]::new('Times New Roman',36,[Drawing.FontStyle]::Regular,[Drawing.GraphicsUnit]::Pixel);$label=[Drawing.Font]::new('Times New Roman',30,[Drawing.FontStyle]::Regular,[Drawing.GraphicsUnit]::Pixel);$big=[Drawing.Font]::new('Times New Roman',49,[Drawing.FontStyle]::Bold,[Drawing.GraphicsUnit]::Pixel)
function Txt($s,$f,$b,$x,$y){$g.DrawString([string]$s,$f,$b,[single]$x,[single]$y)}
function Center($s,$f,$b,$x,$y){$m=$g.MeasureString([string]$s,$f);Txt $s $f $b ($x-$m.Width/2) $y}
function Rect($b,$x,$y,$w,$h){$g.FillRectangle($b,[single]$x,[single]$y,[single]$w,[single]$h);if($h -gt 0 -and $w -gt 0){$g.DrawRectangle($axis,[single]$x,[single]$y,[single]$w,[single]$h)}}
function Line($p,$x1,$y1,$x2,$y2){$g.DrawLine($p,[single]$x1,[single]$y1,[single]$x2,[single]$y2)}
function Chart($x,$y,$w,$h,$title,$subtitle,$labels,$vals,$max,$step,$suffix,$second=$null){
 Txt $title $bold $ink $x $y;Txt $subtitle $small $muted $x ($y+47)
 $left=$x+105;$right=$x+$w-24;$top=$y+145;$bottom=$y+$h-95
 $cw=$right-$left;$ch=$bottom-$top
 for($v=0;$v -le $max;$v+=$step){$py=$bottom-$v/$max*$ch;$null=0;$s="$v$suffix";$tw=$g.MeasureString($s,$small).Width;Txt $s $small $muted ($left-$tw-12) ($py-15);Line $axis ($left-8) $py $left $py}
 Line $axis $left $bottom $right $bottom;Line $axis $left $top $left $bottom
 $n=$vals.Count;$unit=$cw/$n
 for($i=0;$i -lt $n;$i++){
 $cx=$left+($i+0.5)*$unit
 if($null -eq $second){$bw=[math]::Min(125,$unit*.60);$v=[double]$vals[$i];$bh=$v/$max*$ch;Rect $blue ($cx-$bw/2) ($bottom-$bh) $bw $bh;$fmt=if($suffix -eq '%'){"{0:0.0}%"-f $v}else{"{0:0}"-f $v};Center $fmt $label $ink $cx ($bottom-$bh-38)}
 else{
 $bw=$unit*.32;foreach($j in 0,1){$v=if($j -eq 0){[double]$vals[$i]}else{[double]$second[$i]};$bh=$v/$max*$ch;$xx=$cx+($j-1)*$bw;Rect $(if($j -eq 0){$blue}else{$teal}) $xx ($bottom-$bh) ($bw-4) $bh;Center ("{0:0}"-f $v) $small $ink ($xx+$bw/2) ($bottom-$bh-32)}
 }
 Center $labels[$i] $small $ink $cx ($bottom+14)
 }
 if($null -ne $second){Rect $blue ($left+10) ($y+92) 24 24;Txt 'Multiple parties' $small $muted ($left+43) ($y+90);Rect $teal ($left+280) ($y+92) 24 24;Txt 'Both BJP and Congress' $small $muted ($left+313) ($y+90)}
}
function ResetCanvas {
 $script:bmp=[Drawing.Bitmap]::new(1800,1200);$script:bmp.SetResolution(300,300)
 $script:g=[Drawing.Graphics]::FromImage($script:bmp);$script:g.Clear([Drawing.Color]::White);$script:g.SmoothingMode=[Drawing.Drawing2D.SmoothingMode]::AntiAlias;$script:g.TextRenderingHint=[Drawing.Text.TextRenderingHint]::AntiAliasGridFit
}
function SaveFigure($name,$note){
 Txt $note $small $muted 75 1080
 Txt 'Source: Matched ECI / SBI electoral bond disclosures (Dataful 19700), Apr. 2019-Jan. 2024.' $small $muted 75 1125
 $path=Join-Path (Join-Path (Get-Location) "figures") $name;$bmp.Save($path,[Drawing.Imaging.ImageFormat]::Png);$g.Dispose();$bmp.Dispose();Get-Item $path|Select Name,Length
}
$g.Dispose();$bmp.Dispose()
ResetCanvas
Chart 75 70 1650 920 'Diversification by Donation Expenditure' 'Multi-party donors (%)' @('Q1 (lowest)','Q2','Q3','Q4 (highest)') @($q|Sort quartile|%{[double]$_.multi_pct}) 60 10 '%'
SaveFigure 'Donation_Expenditure_Quartiles.png' 'Notes: 214 organizational donors per quartile. Quartiles based on observed total donation value.'
ResetCanvas
$pr=@($period|Where granularity -eq day);$mo=@($period|Where granularity -eq month);$yr=@($period|Where granularity -eq year)
Chart 75 70 1650 920 'Contemporaneous Political Diversification' 'Number of distinct organizational donors' @('Same day','Same month','Same year','Full period') @([double]$pr.multi_party_unique_donors,[double]$mo.multi_party_unique_donors,[double]$yr.multi_party_unique_donors,[double]$summary.multi_party_donors) 200 50 '' @([double]$pr.both_bjp_inc_unique_donors,[double]$mo.both_bjp_inc_unique_donors,[double]$yr.both_bjp_inc_unique_donors,[double]$summary.donors_bjp_and_inc)
SaveFigure 'Contemporaneous_Political_Diversification.png' 'Notes: 856 organizational donors. Same day refers to bond purchase date, not redemption date.'
ResetCanvas
$x=75;$y=70;Txt 'Concentration of Political Donations' $bold $ink $x $y;Txt 'Share of donors and total donation value (%)' $small $muted $x ($y+47)
$bx=$x+70;$bw=1510
foreach($i in 0,1){$v=if($i -eq 0){[double]$summary.multi_party_pct}else{[double]$summary.multi_party_spending_pct};$yy=$y+225+$i*270;$name=if($i -eq 0){'Share of all organizational donors'}else{'Share of total donation value'};Txt $name $font $ink $bx ($yy-50);Rect $pale $bx $yy $bw 125;Rect $blue $bx $yy ($bw*$v/100) 125;Center ("{0:0.0}%"-f $v) $label (Brush '#FFFFFF') ($bx+$bw*$v/200) ($yy+44);Center ("{0:0.0}%"-f (100-$v)) $label $ink ($bx+$bw*$v/100+$bw*(100-$v)/200) ($yy+44)}
Rect $blue ($bx+70) ($y+825) 30 30;Txt 'Multi-party donors' $small $muted ($bx+113) ($y+825);Rect $pale ($bx+700) ($y+825) 30 30;Txt 'Single-party donors' $small $muted ($bx+743) ($y+825)
SaveFigure 'Political_Donation_Concentration.png' 'Notes: Spending shares include all observed bonds purchased by each donor category.'
ResetCanvas
$ord=@('1','2-5','6-20','21-100','101+');$vs=@(foreach($k in $ord){[double]($bins|Where bond_count_bin -eq $k).multi_pct})
Chart 75 70 1650 920 'Number of Bonds and Diversification' 'Multi-party donors (%)' $ord $vs 100 20 '%'
SaveFigure 'Bond_Count_and_Diversification.png' 'Notes: Diversification mechanically requires at least two bonds; the relationship is descriptive, not causal.'

