[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36'

$root = "C:\Users\Dimul\Desktop\LaptopUpdate\half-life-alyx-grub"
$origDir = Join-Path $root "originals"
New-Item -ItemType Directory -Force -Path $origDir | Out-Null

$queries = @('half-life+alyx','half-life+2','city+17','gordon+freeman','combine+soldier','headcrab','half-life+gman','half-life+vortigaunt')

$ids = New-Object System.Collections.Generic.HashSet[string]

foreach ($q in $queries) {
    for ($p = 1; $p -le 3; $p++) {
        $url = "https://wallhaven.cc/search?q=$q&sorting=relevance&page=$p"
        try {
            $r = Invoke-WebRequest -Uri $url -UserAgent $ua -TimeoutSec 30 -UseBasicParsing
            $matches = [regex]::Matches($r.Content, 'href="(https://wallhaven\.cc/w/[a-z0-9]+)"')
            foreach ($m in $matches) {
                $href = $m.Groups[1].Value
                $id = ($href -split '/')[-1]
                [void]$ids.Add($id)
            }
            Write-Host "[$q p$p] total IDs so far: $($ids.Count)"
        } catch {
            Write-Host "FAIL search $q p$p : $_"
        }
        Start-Sleep -Milliseconds 400
    }
}

Write-Host "Total unique wallpaper IDs: $($ids.Count)"

$count = 0
foreach ($id in $ids) {
    if ($count -ge 80) { break }
    $detailUrl = "https://wallhaven.cc/w/$id"
    try {
        $r = Invoke-WebRequest -Uri $detailUrl -UserAgent $ua -TimeoutSec 30 -UseBasicParsing
        $m = [regex]::Match($r.Content, 'src="(https://w\.wallhaven\.cc/full/[^"]+)"')
        if (-not $m.Success) { continue }
        $imgUrl = $m.Groups[1].Value
        $ext = [System.IO.Path]::GetExtension($imgUrl).TrimStart('.')
        if (-not $ext) { $ext = 'jpg' }
        $outPath = Join-Path $origDir "$id.$ext"
        if (Test-Path $outPath) { $count++; continue }
        Invoke-WebRequest -Uri $imgUrl -UserAgent $ua -Headers @{Referer = $detailUrl} -OutFile $outPath -TimeoutSec 60 -UseBasicParsing
        $count++
        if ($count % 10 -eq 0) { Write-Host "Downloaded $count files..." }
    } catch {
        Write-Host "FAIL $id : $_"
    }
    Start-Sleep -Milliseconds 250
}

Write-Host "DONE. Files in originals/: $((Get-ChildItem $origDir).Count)"
