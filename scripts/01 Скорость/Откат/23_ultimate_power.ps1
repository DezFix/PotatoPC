# NAME: Откат: Схема питания как была
# DESC: Возвращает схему питания, которая была до PotatoPC (или «Сбалансированную»), и удаляет копию «Максимальной производительности»
# TAGS: 1
# ICON: undo

#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"

function Invoke-Powercfg {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$PcArgs)
    $prev = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $raw = & powercfg @PcArgs 2>&1
        return [PSCustomObject]@{ Code = $LASTEXITCODE; Text = (($raw | Out-String).Trim()) }
    } finally { $ErrorActionPreference = $prev }
}

try {
    $balanced = '381b4222-f694-41f0-9685-ff5bb260df2e'
    $dir = Join-Path $env:ProgramData 'PotatoPC\backups'
    $snapFiles = @(Get-ChildItem -LiteralPath $dir -Filter 'ultimatepower-*.json' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime)
    $snap = $null
    if ($snapFiles.Count) { try { $snap = Get-Content -LiteralPath $snapFiles[0].FullName -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop } catch {} }

    $target = $balanced
    if ($snap -and [string]$snap.Previous) { $target = [string]$snap.Previous }
    $r = Invoke-Powercfg /setactive $target
    if ($r.Code -ne 0 -and $target -ne $balanced) {
        Write-Output "[!] Прежней схемы уже нет - включаю «Сбалансированную»."
        $r = Invoke-Powercfg /setactive $balanced
    }
    if ($r.Code -ne 0) { throw ("powercfg /setactive: " + $r.Text) }

    # Удаляем копии «Максимальной производительности» (сам шаблон e9a42b02 не трогаем).
    foreach ($line in (Invoke-Powercfg /list).Text -split "`n") {
        if ($line -notmatch '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})\s+\((.+)\)') { continue }
        $g = $Matches[1].ToLowerInvariant(); $title = $Matches[2]
        if ($g -eq 'e9a42b02-d5df-448d-aa00-03f14749eb61') { continue }
        if ($title -notmatch '(?i)Ultimate Performance|Максимальная производительность') { continue }
        if ((Invoke-Powercfg /delete $g).Code -eq 0) { Write-Output ("[*] Удалена схема: " + $title) }
    }
    $snapFiles | Remove-Item -Force -ErrorAction SilentlyContinue
    Write-Output "[OK] Схема питания возвращена."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
