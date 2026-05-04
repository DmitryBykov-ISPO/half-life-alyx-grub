[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36'

$root = "C:\Users\Dimul\Desktop\LaptopUpdate\half-life-alyx-grub"
$origDir = Join-Path $root "originals"
New-Item -ItemType Directory -Force -Path $origDir | Out-Null

# Wallhaven API allows JSON queries. ratios=16x9 filters automatically.
# https://wallhaven.cc/api/v1/search?q=half-life+alyx&ratios=16x9&sorting=relevance&page=1
$queries = @('half-life+alyx','half-life+2','city+17','gordon+freeman','combine+soldier','headcrab','half-life+gman','half-life+vortigaunt')

$allItems = @()

foreach ($q in $queries) {
    for ($p = 1; $p -le 3; $p++) {
        $url = "https://wallhaven.cc/api/v1/search?q=$q&ratios=16x9&atleast=1920x1080&sorting=relevance&page=$p"
        $tries = 0
        while ($tries -lt 3) {
            try {
                $r = Invoke-WebRequest -Uri $url -UserAgent $ua -TimeoutSec 30 -UseBasicParsing
                $j = $r.Content | ConvertFrom-Json
                $allItems += $j.data
                Write-Host "[$q p$p] +$($j.data.Count) items, total $($allItems.Count)"
                Start-Sleep -Seconds 2
                break
            } catch {
                $tries++
                Write-Host "RETRY $q p$p (attempt $tries)"
                Start-Sleep -Seconds 5
            }
        }
    }
}

# Deduplicate by id
$unique = @{}
foreach ($item in $allItems) {
    if (-not $unique.ContainsKey($item.id)) {
        $unique[$item.id] = $item
    }
}

Write-Host "Total unique items: $($unique.Count)"

$count = 0
$target = 60
foreach ($id in $unique.Keys) {
    if ($count -ge $target) { break }
    $item = $unique[$id]
    $imgUrl = $item.path
    $ext = [System.IO.Path]::GetExtension($imgUrl).TrimStart('.')
    if (-not $ext) { $ext = 'jpg' }
    $outPath = Join-Path $origDir "$id.$ext"
    if (Test-Path $outPath) { $count++; continue }

    $tries = 0
    $ok = $false
    while ($tries -lt 3 -and -not $ok) {
        try {
            Invoke-WebRequest -Uri $imgUrl -UserAgent $ua -Headers @{Referer = "https://wallhaven.cc/w/$id"} -OutFile $outPath -TimeoutSec 60 -UseBasicParsing
            $count++
            $ok = $true
            if ($count % 5 -eq 0) { Write-Host "Downloaded $count files..." }
        } catch {
            $tries++
            Start-Sleep -Seconds 4
        }
    }
    Start-Sleep -Milliseconds 800
}

Write-Host "DONE. Files in originals/: $((Get-ChildItem $origDir).Count)"
