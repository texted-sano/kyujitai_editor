# =====================================================================
# 共通処理：fonts フォルダを調べて fonts\manifest.js（プルダウンの一覧）を書き出す
# =====================================================================
function Write-FontManifest([string]$Root) {
    $fontsDir = Join-Path $Root 'fonts'
    if (-not (Test-Path $fontsDir)) { New-Item -ItemType Directory -Path $fontsDir | Out-Null }
    $exts = @('.ttf', '.ttc', '.otc')
    $files = Get-ChildItem -Path $fontsDir -Recurse -File |
        Where-Object { $exts -contains $_.Extension.ToLower() } |
        ForEach-Object { $_.FullName.Substring($fontsDir.Length + 1).Replace('\', '/') } |
        Sort-Object
    $items = ($files | ForEach-Object { '  "' + ($_ -replace '"', '\"') + '"' }) -join ",`r`n"
    $js = "// fonts フォルダ内のフォント一覧（起動.bat が実行のたびに作り直します）`r`n" +
          "window.FONT_MANIFEST = {`r`n `"files`": [`r`n$items`r`n ]`r`n};`r`n"
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText((Join-Path $fontsDir 'manifest.js'), $js, $utf8)
    return @($files).Count
}
