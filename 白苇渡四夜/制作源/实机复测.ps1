param([string]$DoraUrl = 'http://127.0.0.1:8866')

$ErrorActionPreference = 'Stop'
$base = Split-Path $PSScriptRoot
$qaRoot = Join-Path $base ('.qa-' + [guid]::NewGuid().ToString('N'))
$project = Join-Path $qaRoot 'game'
$screens = (Join-Path $base '实机截图').Replace('\','/')
$qaShots = (Join-Path $qaRoot 'captures').Replace('\','/')
$headers = @{'Sec-Fetch-Site'='same-origin'}

function Invoke-Dora($route,$data) {
    $body = $data | ConvertTo-Json -Compress -Depth 6
    $body = [regex]::Replace($body,'[^\x00-\x7F]',{param($m) '\u{0:x4}' -f [int][char]$m.Value})
    Invoke-RestMethod "$DoraUrl/$route" -Method Post -Headers $headers -ContentType 'application/json' -Body $body -TimeoutSec 24
}

New-Item -ItemType Directory -Path $qaRoot,$qaShots -Force | Out-Null
Copy-Item -LiteralPath (Join-Path $base 'game') -Destination $qaRoot -Recurse
$main = Join-Path $project 'init.lua'
$checkpoint = Join-Path $project 'checkpoint.lua'
$newSave = (Join-Path $qaRoot 'checkpoint.json').Replace('\','/')
$driver = (Get-Content -LiteralPath (Join-Path $base '运行验证片段.lua') -Raw -Encoding utf8).Replace('QA_OUTPUT',$qaShots)
$landDriver = Get-Content -LiteralPath (Join-Path $PSScriptRoot '步行验证片段.lua') -Raw -Encoding utf8
$driver = $landDriver + [Environment]::NewLine + $driver
$driver = $driver -replace '\[(CampaignQA|AttackQA|MapQA|TerrainQA|FerryQA)\]', '[R13 $1]'
$driver = $driver.Replace('[R9 LandQA]', '[R13 LandQA]')
$code = Get-Content -LiteralPath $main -Raw -Encoding utf8
$resetCall = 'reset(Checkpoint.read())'
$frame = '  layoutViewport(size.width,size.height)'
$nl = [Environment]::NewLine
if (!$code.Contains($resetCall) -or !$code.Contains($frame)) { throw 'QA injection anchors changed.' }
$code.Replace($resetCall,$driver+$nl+$resetCall+$nl+'verifyLandWorld()'+$nl+'verifyTerraces()'+$nl+'verifyWreckFerry()').Replace($frame,$frame+$nl+'  verify()') | Set-Content -LiteralPath $main -Encoding utf8NoBOM
$saveCode = Get-Content -LiteralPath $checkpoint -Raw -Encoding utf8
[regex]::Replace($saveCode,'(?m)^local filename=.*$',"local filename=[[$newSave]]") | Set-Content -LiteralPath $checkpoint -Encoding utf8NoBOM
$project = $project.Replace('\','/')

$previous = (Invoke-Dora 'log' @{count=160}).log
$run = Invoke-Dora 'run' @{file="$project/init.lua";projectRoot=$project;asProj=$true;waitForFrame=$true}
if (!$run.success) { throw "QA startup failed. $($run.err)" }
Invoke-Dora 'ide' @{action='hide'} | Out-Null
$deadline = (Get-Date).AddSeconds(100)
do {
    Start-Sleep -Seconds 2
    $log = (Invoke-Dora 'log' @{count=160}).log
    $newLines = @($log -split '\r?\n' | Where-Object { $_ -and !$previous.Contains($_) })
    $markers = @($newLines | Where-Object { $_ -match '\[R13 (CampaignQA|AttackQA|MapQA|LandQA|TerrainQA|FerryQA)\]' })
    $written = @(Get-ChildItem -LiteralPath $qaShots -Filter 'map_*.png')
    $trailShots = @(Get-ChildItem -LiteralPath $qaShots -Filter 'terrace_*.png')
    $routeShots = @(Get-ChildItem -LiteralPath $qaShots -Filter 'route_*.png')
    $ferryShots = @(Get-ChildItem -LiteralPath $qaShots -Filter 'ferry_*.png')
    $failed = @($newLines | Where-Object { $_ -match '\[error\]' })
    if ($failed) { throw ($newLines[-([Math]::Min(20,$newLines.Count))..-1] -join $nl) }
} until (($markers.Count -eq 7 -and $written.Count -eq 13 -and $trailShots.Count -eq 2 -and $routeShots.Count -eq 5 -and $ferryShots.Count -eq 4) -or (Get-Date) -gt $deadline)
if ($markers.Count -ne 7 -or $written.Count -ne 13 -or $trailShots.Count -ne 2 -or $routeShots.Count -ne 5 -or $ferryShots.Count -ne 4) {
    throw "QA incomplete. Markers=$($markers.Count), scene images=$($written.Count), terraces=$($trailShots.Count), routes=$($routeShots.Count), ferries=$($ferryShots.Count). $($newLines -join $nl)"
}

New-Item -ItemType Directory -Path $screens -Force | Out-Null
Get-ChildItem -LiteralPath $qaShots -Filter '*.png' | Copy-Item -Destination $screens
& (Join-Path $base '运行白苇渡.ps1') -DoraUrl $DoraUrl
$markers
