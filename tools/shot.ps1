# Crops a game screenshot to one window and pixelates the character names in it, for docs/screenshots.
# Names are found per text row inside a column: the first -Words words of each row (gaps of -Gap px or
# more split words) are pixelated in blocks as tall as the row, so colours stay but letters don't.
# -Boxes "x,y,w,h;..." (crop coordinates) are pixelated whole (a title bar, say).
#   powershell -File tools/shot.ps1 -Src <jpg> -Out docs/screenshots/x.png -Crop "x,y,w,h" [-Col "x0,x1,y0,y1" -Words 2]
# Always look at the result before committing it: names in images must be unreadable.
param(
    [Parameter(Mandatory = $true)][string]$Src, [Parameter(Mandatory = $true)][string]$Out,
    [Parameter(Mandatory = $true)][string]$Crop, [string]$Col = "", [int]$Words = 2, [int]$Gap = 4,
    [string]$Boxes = "", [int]$Lum = 75
)
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName PresentationCore
$c = $Crop -split "," | ForEach-Object { [int]$_ }
$fs = [IO.File]::OpenRead((Resolve-Path $Src))
try { $frame = [Windows.Media.Imaging.BitmapDecoder]::Create($fs, "None", "OnLoad").Frames[0] } finally { $fs.Close() }
$bgra = New-Object Windows.Media.Imaging.FormatConvertedBitmap($frame, [Windows.Media.PixelFormats]::Bgra32, $null, 0)
$W = $c[2]; $H = $c[3]; $stride = $W * 4
$px = New-Object byte[] ($stride * $H)
$bgra.CopyPixels((New-Object Windows.Int32Rect($c[0], $c[1], $W, $H)), $px, $stride, 0)

function Lum([int]$x, [int]$y) { $i = $y * $stride + $x * 4; return 0.11 * $px[$i] + 0.59 * $px[$i + 1] + 0.3 * $px[$i + 2] }
function Pixelate([int]$x0, [int]$y0, [int]$x1, [int]$y1, [int]$block) {
    $x0 = [Math]::Max(0, $x0); $y0 = [Math]::Max(0, $y0); $x1 = [Math]::Min($W - 1, $x1); $y1 = [Math]::Min($H - 1, $y1)
    for ($by = $y0; $by -le $y1; $by += $block) {
        for ($bx = $x0; $bx -le $x1; $bx += $block) {
            $ey = [Math]::Min($y1, $by + $block - 1); $ex = [Math]::Min($x1, $bx + $block - 1)
            $s = @(0, 0, 0); $n = 0
            for ($y = $by; $y -le $ey; $y++) { for ($x = $bx; $x -le $ex; $x++) { $i = $y * $stride + $x * 4; $s[0] += $px[$i]; $s[1] += $px[$i + 1]; $s[2] += $px[$i + 2]; $n++ } }
            for ($y = $by; $y -le $ey; $y++) { for ($x = $bx; $x -le $ex; $x++) { $i = $y * $stride + $x * 4; $px[$i] = [byte]($s[0] / $n); $px[$i + 1] = [byte]($s[1] / $n); $px[$i + 2] = [byte]($s[2] / $n) } }
        }
    }
}

$rows = 0
if ($Col) {
    $k = $Col -split "," | ForEach-Object { [int]$_ }
    $x0 = $k[0]; $x1 = $k[1]; $yA = $k[2]; $yB = [Math]::Min($H - 1, $k[3])
    $hasText = @(for ($y = $yA; $y -le $yB; $y++) { $t = $false; for ($x = $x0; $x -le $x1; $x++) { if ((Lum $x $y) -gt $Lum) { $t = $true; break } }; $t })
    $y = 0
    while ($y -lt $hasText.Count) {
        if (-not $hasText[$y]) { $y++; continue }
        $s = $y; while ($y -lt $hasText.Count -and $hasText[$y]) { $y++ }
        $r0 = $yA + $s; $r1 = $yA + $y - 1
        if ($r1 - $r0 -lt 5) { continue } # specks, not a text row
        $cols = @(for ($x = $x0; $x -le $x1; $x++) { $t = $false; for ($yy = $r0; $yy -le $r1; $yy++) { if ((Lum $x $yy) -gt $Lum) { $t = $true; break } }; $t })
        $found = @(); $x = 0
        while ($x -lt $cols.Count) {
            if (-not $cols[$x]) { $x++; continue }
            $ws = $x; $we = $x
            while ($x -lt $cols.Count) {
                if ($cols[$x]) { $we = $x; $x++; continue }
                $g = 0; while ($x + $g -lt $cols.Count -and -not $cols[$x + $g]) { $g++ }
                if ($g -ge $Gap) { break }; $x += $g
            }
            $found += , @(($x0 + $ws), ($x0 + $we))
            if ($found.Count -ge $Words) { break }
        }
        if ($found.Count) {
            $blk = $r1 - $r0 + 5
            Pixelate ($found[0][0] - 2) ($r0 - 2) ($found[$found.Count - 1][1] + 2) ($r1 + 2) $blk
            $rows++
        }
    }
}
foreach ($b in ($Boxes -split ";" | Where-Object { $_ })) {
    $q = $b -split "," | ForEach-Object { [int]$_ }
    Pixelate $q[0] $q[1] ($q[0] + $q[2]) ($q[1] + $q[3]) ([Math]::Max(8, [int]($q[3] / 1.5)))
}

$bmp = [Windows.Media.Imaging.BitmapSource]::Create($W, $H, 96, 96, [Windows.Media.PixelFormats]::Bgra32, $null, $px, $stride)
$enc = New-Object Windows.Media.Imaging.PngBitmapEncoder
$enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
New-Item -ItemType Directory -Force (Split-Path $Out) | Out-Null
$o = [IO.File]::Create($Out); try { $enc.Save($o) } finally { $o.Close() }
Write-Host "Wrote $Out ($W x $H, $rows name rows pixelated)"
