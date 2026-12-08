# =====================================================================
# Windows に標準で入っている日本語フォント（＋Century）を fonts\windows にコピーする
#   ※ Microsoft のフォントは再配布できないため、GitHub には置かずローカルだけで使います
# =====================================================================
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'common.ps1')

# コピーするフォント（ファイル名 = 表示名）
$targets = [ordered]@{
    'msgothic.ttc'          = 'MS ゴシック（MS Pゴシック・MS UI Gothic 入り）'
    'msmincho.ttc'          = 'MS 明朝（MS P明朝 入り）'
    'YuGothL.ttc'           = '游ゴシック Light'
    'YuGothR.ttc'           = '游ゴシック Regular'
    'YuGothM.ttc'           = '游ゴシック Medium'
    'YuGothB.ttc'           = '游ゴシック Bold'
    'yuminl.ttf'            = '游明朝 Light'
    'yumin.ttf'             = '游明朝 Regular'
    'yumindb.ttf'           = '游明朝 DemiBold'
    'meiryo.ttc'            = 'メイリオ Regular'
    'meiryob.ttc'           = 'メイリオ Bold'
    'BIZ-UDGothicR.ttc'     = 'BIZ UDゴシック Regular'
    'BIZ-UDGothicB.ttc'     = 'BIZ UDゴシック Bold'
    'BIZ-UDMinchoM.ttc'     = 'BIZ UD明朝 Medium'
    'UDDigiKyokashoN-R.ttc' = 'UDデジタル教科書体 Regular'
    'UDDigiKyokashoN-B.ttc' = 'UDデジタル教科書体 Bold'
    'CENTURY.TTF'           = 'Century（欧文のみ）'
}
$sources = @((Join-Path $env:WINDIR 'Fonts'), (Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'))
$dest = Join-Path $Root 'fonts\windows'
if (-not (Test-Path $dest)) { New-Item -ItemType Directory -Path $dest | Out-Null }

$ok = 0; $missing = @()
foreach ($name in $targets.Keys) {
    $src = $sources | ForEach-Object { Join-Path $_ $name } | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if ($src) {
        Copy-Item -LiteralPath $src -Destination (Join-Path $dest $name) -Force
        Write-Host ("  コピー: {0}  ({1})" -f $targets[$name], $name)
        $ok++
    } else {
        $missing += ("{0}  ({1})" -f $targets[$name], $name)
    }
}
$count = Write-FontManifest $Root
Write-Host ''
Write-Host "$ok 個のフォントを fonts\windows にコピーしました（fonts フォルダ全体で $count 個）。"
if ($missing.Count) {
    Write-Host 'このPCに見つからなかったフォント：'
    $missing | ForEach-Object { Write-Host "  $_" }
}
