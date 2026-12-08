# =====================================================================
# 旧字体エディタ ローカル起動
#   1) fonts フォルダを調べて一覧（fonts\manifest.js）を作り直す
#   2) このPCの中だけで動く小さなWebサーバー（127.0.0.1）を立てる
#   3) ブラウザで index.html を開く
#   ※ index.html を直接開くとブラウザの制限で fonts フォルダを読めないため、この方法で開きます
#   ※ 外部には公開されません（自分のPCからしか接続できません）
# =====================================================================
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'common.ps1')

$count = Write-FontManifest $Root
Write-Host "fonts フォルダから $count 個のフォントを検出しました。"

# 空いているポートを探す
$listener = $null
foreach ($port in 8642..8662) {
    try {
        $l = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, $port)
        $l.Start(); $listener = $l; break
    } catch { }
}
if (-not $listener) { Write-Host '使えるポートが見つかりませんでした。'; Read-Host 'Enterで終了'; exit 1 }
$port = $listener.LocalEndpoint.Port
$url = "http://localhost:$port/index.html"
Write-Host "起動しました：$url"
Write-Host 'このウィンドウを閉じるとツールの読み込みが止まります（使い終わったら閉じてください）。'
Start-Process $url

$types = @{
    '.html' = 'text/html; charset=utf-8'; '.js' = 'text/javascript; charset=utf-8'; '.css' = 'text/css; charset=utf-8'
    '.json' = 'application/json; charset=utf-8'; '.ttf' = 'font/ttf'; '.ttc' = 'font/collection'; '.otc' = 'font/collection'
    '.otf' = 'font/otf'; '.png' = 'image/png'; '.svg' = 'image/svg+xml'; '.ico' = 'image/x-icon'; '.md' = 'text/plain; charset=utf-8'
}
$rootFull = [System.IO.Path]::GetFullPath($Root)

function Send-Response($stream, [int]$code, [string]$status, [string]$ctype, [byte[]]$body) {
    $head = "HTTP/1.1 $code $status`r`nContent-Type: $ctype`r`nContent-Length: $($body.Length)`r`nCache-Control: no-store`r`nConnection: close`r`n`r`n"
    $hb = [System.Text.Encoding]::ASCII.GetBytes($head)
    $stream.Write($hb, 0, $hb.Length)
    if ($body.Length -gt 0) { $stream.Write($body, 0, $body.Length) }
}

while ($true) {
    $client = $listener.AcceptTcpClient()
    try {
        $stream = $client.GetStream()
        $reader = New-Object System.IO.StreamReader($stream, [System.Text.Encoding]::ASCII, $false, 8192, $true)
        $line = $reader.ReadLine()
        while ($true) { $h = $reader.ReadLine(); if ($null -eq $h -or $h -eq '') { break } }
        if (-not $line) { continue }
        $parts = $line.Split(' ')
        $path = $parts[1].Split('?')[0]
        $path = [System.Uri]::UnescapeDataString($path)
        if ($path -eq '/') { $path = '/index.html' }
        # 一覧はリクエストのたびに作り直す（fonts フォルダに追加したフォントがすぐ反映される）
        if ($path -eq '/fonts/manifest.js') { [void](Write-FontManifest $Root) }
        $full = [System.IO.Path]::GetFullPath((Join-Path $rootFull ($path.TrimStart('/').Replace('/', '\'))))
        if (-not $full.StartsWith($rootFull, [System.StringComparison]::OrdinalIgnoreCase) -or -not (Test-Path -LiteralPath $full -PathType Leaf)) {
            Send-Response $stream 404 'Not Found' 'text/plain; charset=utf-8' ([System.Text.Encoding]::UTF8.GetBytes('not found'))
        } else {
            $ext = [System.IO.Path]::GetExtension($full).ToLower()
            $ctype = if ($types.ContainsKey($ext)) { $types[$ext] } else { 'application/octet-stream' }
            Send-Response $stream 200 'OK' $ctype ([System.IO.File]::ReadAllBytes($full))
        }
    } catch {
    } finally {
        $client.Close()
    }
}
