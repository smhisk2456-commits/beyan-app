# HadeethEnc.com (IslamHouse) Türkçe hadis verisini en son yayımlanan sürüme göre günceller.
# Kullanım: powershell -ExecutionPolicy Bypass -File tools/update_hadeethenc.ps1
$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$outFile = Join-Path $repoRoot 'assets\data\hadeethenc_tr.json'

$listResp = Invoke-RestMethod -Uri 'https://hadeethenc.com/api/v1/hadeeths/list/?language=tr&category_id=1&page=1&per_page=30' -TimeoutSec 20
$ids = @('4498')
foreach ($item in $listResp.data) {
    if ($item.id -ne '4498' -and $ids.Count -lt 30) {
        $ids += [string]$item.id
    }
}

$results = @()
foreach ($id in $ids) {
    $h = Invoke-RestMethod -Uri "https://hadeethenc.com/api/v1/hadeeths/one/?language=tr&id=$id" -TimeoutSec 15
    if ($h.hadeeth -and $h.title) {
        $results += [ordered]@{
            id          = [string]$h.id
            title       = [string]$h.title
            hadeeth     = [string]$h.hadeeth
            hadeeth_ar  = [string]$h.hadeeth_ar
            attribution = [string]$h.attribution
            grade       = [string]$h.grade
            explanation = [string]$h.explanation
            hints       = @($h.hints | ForEach-Object { ([string]$_).Trim() } | Where-Object { $_ -ne '' })
            source      = 'HadeethEnc.com'
        }
    }
}

$payload = [ordered]@{
    source     = 'HadeethEnc.com'
    language   = 'tr'
    updated_at = (Get-Date -Format 'yyyy-MM-dd')
    count      = $results.Count
    hadiths    = $results
}

$json = $payload | ConvertTo-Json -Depth 6
[System.IO.File]::WriteAllText($outFile, $json, [System.Text.UTF8Encoding]::new($false))
Write-Output "Updated $outFile with $($results.Count) verified HadeethEnc.com hadiths."
