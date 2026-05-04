[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36'

$root = "C:\Users\Dimul\Desktop\LaptopUpdate\half-life-alyx-grub"
$origDir = Join-Path $root "originals"
New-Item -ItemType Directory -Force -Path $origDir | Out-Null

# v3: gather a smaller set quickly. Use only the queries that worked first time.
$queries = @('half-life+alyx','half-life+2','gordon+freeman')

$allItems = @{}

foreach ($q in $queries) {
    for ($p = 1; $p -le 2; $p++) {
        $url = "https://wallhaven.cc/api/v1/search?q=$q&ratios=16x9&atleast=1920x1080&sorting=relevance&page=$p"
        try {
            $r = Invoke-WebRequest -Uri $url -UserAgent $ua -TimeoutSec 25 -UseBasicParsing
            $j = $r.Content | ConvertFrom-Json
            foreach ($it in $j.data) {
                if (-not $allItems.ContainsKey($it.id)) { $allItems[$it.id] = $it }
            }
            Write-Host "[$q p$p] total $($allItems.Count)"
            Start-Sleep -Seconds 3
        } catch {
            Write-Host "FAIL listing $q p$p"
            Start-Sleep -Seconds 8
        }
    }
}

Write-Host "Items to try downloading: $($allItems.Count)"

$count = 0
$target = 40
foreach ($id in $allItems.Keys) {
    if ($count -ge $target) { break }
    $item = $allItems[$id]
    $imgUrl = $item.path
    $ext = [System.IO.Path]::GetExtension($imgUrl).TrimStart('.')
    if (-not $ext) { $ext = 'jpg' }
    $outPath = Join-Path $origDir "$id.$ext"
    if (Test-Path $outPath) { $count++; continue }

    $tries = 0
    $ok = $false
    while ($tries -lt 2 -and -not $ok) {
        try {
            Invoke-WebRequest -Uri $imgUrl -UserAgent $ua -Headers @{Referer = "https://wallhaven.cc/w/$id"} -OutFile $outPath -TimeoutSec 45 -UseBasicParsing
            $count++
            $ok = $true
            Write-Host "[$count/$target] $id.$ext"
        } catch {
            $tries++
            Start-Sleep -Seconds 6
        }
    }
    Start-Sleep -Milliseconds 1500
}

Write-Host "DONE. Files in originals: $((Get-ChildItem $origDir).Count)"
