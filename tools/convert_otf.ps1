# =====================================================================
# OTF（CFF）→ TTF 一括変換（FontForge を使用）
#   使い方：フォントの入ったフォルダ（またはフォントファイル）を「OTFをTTFに変換.bat」にドロップ
#   変換したTTFは fonts\converted に保存 → ツールの「収録フォントから選ぶ」に並びます
#   以前 FontForge で手作業していた「CIDの単一化・EM 2048・TrueType で書き出し」を自動で行います
#   （フォント名・Regular・コードページ 932 はツールの書き出し画面で設定します）
# =====================================================================
param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Paths)
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'common.ps1')

if (-not $Paths -or $Paths.Count -eq 0) {
    Write-Host 'フォントの入ったフォルダ（またはフォントファイル）を、このバッチにドラッグ＆ドロップしてください。'
    exit 1
}

# FontForge（ffpython.exe）を探す
$bases = @($env:ProgramFiles, ${env:ProgramFiles(x86)}, (Join-Path $env:LOCALAPPDATA 'Programs')) | Where-Object { $_ }
$candidates = foreach ($b in $bases) { Join-Path $b 'FontForgeBuilds\bin\ffpython.exe'; Join-Path $b 'FontForgeBuilds\bin\fontforge.exe' }
$ffpython = $candidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $ffpython) {
    Write-Host 'FontForge が見つかりませんでした。FontForge（https://fontforge.org/）をインストールしてから再実行してください。'
    Write-Host '探した場所：'; $candidates | ForEach-Object { Write-Host "  $_" }
    exit 1
}

# 対象ファイルを集める（フォルダはサブフォルダも含める）
$exts = @('.otf', '.ttf')
$files = foreach ($p in $Paths) {
    if (Test-Path -LiteralPath $p -PathType Container) {
        Get-ChildItem -LiteralPath $p -Recurse -File | Where-Object { $exts -contains $_.Extension.ToLower() }
    } elseif (Test-Path -LiteralPath $p -PathType Leaf) { Get-Item -LiteralPath $p }
}
$files = @($files)
if ($files.Count -eq 0) { Write-Host '.otf / .ttf が見つかりませんでした。'; exit 1 }

$outDir = Join-Path $Root 'fonts\converted'
if (-not (Test-Path $outDir)) { New-Item -ItemType Directory -Path $outDir | Out-Null }
# 日本語を含むパスを FontForge に渡すと失敗することがあるため、作業用の英字フォルダ経由で変換する
$work = Join-Path $env:TEMP ('kyujitai_conv_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $work | Out-Null
$script = Join-Path $PSScriptRoot 'otf2ttf.py'
Copy-Item -LiteralPath $script -Destination (Join-Path $work 'otf2ttf.py')

$done = 0; $skipped = 0; $failed = 0; $i = 0
foreach ($f in $files) {
    $i++
    Write-Host ("[{0}/{1}] {2}" -f $i, $files.Count, $f.Name)
    $in = Join-Path $work ("in$i" + $f.Extension.ToLower())
    $out = Join-Path $work ("out$i.ttf")
    Copy-Item -LiteralPath $f.FullName -Destination $in
    # FontForge は通常のメッセージも標準エラーに出すため、ここだけエラーで止めない
    $ErrorActionPreference = 'Continue'
    if ($ffpython -like '*ffpython.exe') { $log = & $ffpython (Join-Path $work 'otf2ttf.py') $in $out 2>&1 }
    else { $log = & $ffpython -lang=py -script (Join-Path $work 'otf2ttf.py') $in $out 2>&1 }
    $code = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($code -eq 0 -and (Test-Path $out)) {
        $dst = Join-Path $outDir ($f.BaseName + '.ttf')
        Move-Item -LiteralPath $out -Destination $dst -Force
        Write-Host "    → 変換しました：fonts\converted\$($f.BaseName).ttf"
        $done++
    } elseif ($code -eq 2) {
        Write-Host '    → 既に TrueType 形式のため変換不要です（そのまま fonts フォルダに入れて使えます）'
        $skipped++
    } else {
        Write-Host '    → 失敗しました'
        ($log | Where-Object { "$_" -match 'FAIL' }) | ForEach-Object { Write-Host "      $_" }
        $failed++
    }
    Remove-Item -LiteralPath $in -Force -ErrorAction SilentlyContinue
}
Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
[void](Write-FontManifest $Root)
Write-Host ''
Write-Host "完了：変換 $done 件 ／ 変換不要 $skipped 件 ／ 失敗 $failed 件"
Write-Host '変換したフォントは、ツールの「収録フォントから選ぶ」に表示されます。'
