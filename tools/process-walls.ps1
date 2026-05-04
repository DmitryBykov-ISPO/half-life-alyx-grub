Add-Type -AssemblyName System.Drawing

$root = "C:\Users\Dimul\Desktop\LaptopUpdate\half-life-alyx-grub"
$origDir = Join-Path $root "originals"
$bgDir   = Join-Path $root "halflifealyx\backgrounds"
$prevDir = Join-Path $root "preview"

New-Item -ItemType Directory -Force -Path $bgDir | Out-Null
New-Item -ItemType Directory -Force -Path $prevDir | Out-Null

$resolutions = @(
    @{ W=1366; H=768  },
    @{ W=1920; H=1080 },
    @{ W=2560; H=1440 }
)
$prevW = 384
$prevH = 216

function Get-JpegEncoder {
    [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
}

function Save-Jpeg {
    param($bmp, $path, [long]$qual)
    $enc = Get-JpegEncoder
    $eps = New-Object System.Drawing.Imaging.EncoderParameters 1
    $eps.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, $qual)
    $bmp.Save($path, $enc, $eps)
}

function Resize-Crop {
    param($src, [int]$tw, [int]$th)
    $sw = $src.Width
    $sh = $src.Height
    $srcRatio = $sw / $sh
    $tgtRatio = $tw / $th
    # Crop to target ratio
    if ([Math]::Abs($srcRatio - $tgtRatio) -gt 0.01) {
        if ($srcRatio -gt $tgtRatio) {
            $newW = [int]($sh * $tgtRatio)
            $cropX = [int](($sw - $newW) / 2)
            $rect = New-Object System.Drawing.Rectangle $cropX, 0, $newW, $sh
        } else {
            $newH = [int]($sw / $tgtRatio)
            $cropY = [int](($sh - $newH) / 2)
            $rect = New-Object System.Drawing.Rectangle 0, $cropY, $sw, $newH
        }
        $cropped = $src.Clone($rect, $src.PixelFormat)
    } else {
        $cropped = $src.Clone()
    }
    $dst = New-Object System.Drawing.Bitmap $tw, $th
    $g = [System.Drawing.Graphics]::FromImage($dst)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.DrawImage($cropped, 0, 0, $tw, $th)
    $g.Dispose()
    $cropped.Dispose()
    return $dst
}

$files = Get-ChildItem $origDir -File | Where-Object { $_.Extension -in '.jpg','.jpeg','.png' }
$kept = 0
$skipped = 0
foreach ($f in $files) {
    try {
        $img = [System.Drawing.Bitmap]::FromFile($f.FullName)
        $w = $img.Width; $h = $img.Height
        # Filter 16:9 (allow tolerance)
        $ratio = $w / $h
        if ([Math]::Abs($ratio - (16.0/9.0)) -gt 0.05) {
            $img.Dispose()
            $skipped++
            continue
        }
        # Need at least 1920x1080
        if ($w -lt 1366) {
            $img.Dispose()
            $skipped++
            continue
        }
        $stem = [System.IO.Path]::GetFileNameWithoutExtension($f.Name)
        # Resize to 3 resolutions
        foreach ($res in $resolutions) {
            $rs = Resize-Crop -src $img -tw $res.W -th $res.H
            $outName = "$stem`_$($res.W)x$($res.H).jpg"
            $outPath = Join-Path $bgDir $outName
            Save-Jpeg -bmp $rs -path $outPath -qual 88
            $rs.Dispose()
        }
        # Preview 384x216 q80
        $rp = Resize-Crop -src $img -tw $prevW -th $prevH
        Save-Jpeg -bmp $rp -path (Join-Path $prevDir "$stem.jpg") -qual 80
        $rp.Dispose()
        $img.Dispose()
        $kept++
    } catch {
        Write-Host "ERR $($f.Name): $_"
    }
}
Write-Host "Kept: $kept, Skipped: $skipped"
