# v4: parallel-ish download with strict timeouts via WebClient
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
[Net.ServicePointManager]::DefaultConnectionLimit = 8
$ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36'

$root = "C:\Users\Dimul\Desktop\LaptopUpdate\half-life-alyx-grub"
$origDir = Join-Path $root "originals"
New-Item -ItemType Directory -Force -Path $origDir | Out-Null

$queries = @('half-life+alyx','half-life+2','gordon+freeman')
$allItems = @{}

foreach ($q in $queries) {
    for ($p = 1; $p -le 2; $p++) {
        $url = "https://wallhaven.cc/api/v1/search?q=$q&ratios=16x9&atleast=1920x1080&sorting=relevance&page=$p"
        try {
            $r = Invoke-WebRequest -Uri $url -UserAgent $ua -TimeoutSec 25 -UseBasicParsing
            $j = $r.Content | ConvertFrom-Json
            foreach ($it in $j.data) {
                if (-not $allItems.ContainsKey($it.id)) {
                    # Skip large PNGs (>5MB) — slow and unnecessary
                    if ($it.file_size -lt 6000000) {
                        $allItems[$it.id] = $it
                    }
                }
            }
            Write-Host "[$q p$p] kept $($allItems.Count)"
            Start-Sleep -Seconds 2
        } catch {
            Write-Host "FAIL listing $q p$p"
            Start-Sleep -Seconds 6
        }
    }
}

Write-Host "Items to try downloading: $($allItems.Count)"

# Use HttpClient with strict timeout
Add-Type -AssemblyName System.Net.Http
$handler = New-Object System.Net.Http.HttpClientHandler
$client = New-Object System.Net.Http.HttpClient($handler)
$client.Timeout = [TimeSpan]::FromSeconds(20)
$client.DefaultRequestHeaders.UserAgent.ParseAdd($ua)

$count = 0
$target = 32
$sortedKeys = $allItems.Keys | Sort-Object { Get-Random }

foreach ($id in $sortedKeys) {
    if ($count -ge $target) { break }
    $item = $allItems[$id]
    $imgUrl = $item.path
    $ext = [System.IO.Path]::GetExtension($imgUrl).TrimStart('.')
    if (-not $ext) { $ext = 'jpg' }
    $outPath = Join-Path $origDir "$id.$ext"
    if (Test-Path $outPath) { $count++; continue }

    try {
        $req = New-Object System.Net.Http.HttpRequestMessage 'GET', $imgUrl
        $req.Headers.Referrer = "https://wallhaven.cc/w/$id"
        $resp = $client.SendAsync($req, [System.Net.Http.HttpCompletionOption]::ResponseHeadersRead).GetAwaiter().GetResult()
        if (-not $resp.IsSuccessStatusCode) { continue }
        $stream = $resp.Content.ReadAsStreamAsync().GetAwaiter().GetResult()
        $fs = [System.IO.File]::Create($outPath)
        $stream.CopyTo($fs)
        $fs.Close()
        $stream.Close()
        $resp.Dispose()
        $count++
        Write-Host "[$count/$target] $id.$ext"
    } catch {
        Write-Host "skip $id (timeout/error)"
        if (Test-Path $outPath) { Remove-Item $outPath -Force -ErrorAction SilentlyContinue }
    }
    Start-Sleep -Milliseconds 500
}

Write-Host "DONE. Files in originals: $((Get-ChildItem $origDir).Count)"
