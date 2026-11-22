param([string]$DoraUrl = 'http://127.0.0.1:8866')
$ErrorActionPreference = 'Stop'
$project = (Join-Path $PSScriptRoot 'game').Replace('\','/')
$headers = @{'Sec-Fetch-Site' = 'same-origin'}
$body = @{file="$project/init.lua";projectRoot=$project;asProj=$true;waitForFrame=$true} | ConvertTo-Json -Compress
$body = [regex]::Replace($body, '[^\x00-\x7F]', {param($m) '\u{0:x4}' -f [int][char]$m.Value})
$result = Invoke-RestMethod "$DoraUrl/run" -Method Post -Headers $headers -ContentType 'application/json' -Body $body
if (-not $result.success) { throw "Dora failed to start the map. $($result.err)" }
Invoke-RestMethod "$DoraUrl/ide" -Method Post -Headers $headers -ContentType 'application/json' -Body '{"action":"hide"}' | Out-Null
Write-Output 'The Baiweidu four-night campaign is running in Dora SSR.'

