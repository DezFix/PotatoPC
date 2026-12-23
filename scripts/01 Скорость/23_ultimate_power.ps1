# NAME: Схема питания «Максимальная производительность» (только настольный ПК)
# DESC: Скрытая схема Windows для мощных ПК: процессор и устройства не экономят энергию ни в какой момент. Быстрее отклик в играх, но выше расход электричества и нагрев. На ноутбуке не включается. Вместо «Высокой производительности», вместе их отмечать не нужно
# TAGS: 1
# ICON: power
# CHECK: (powercfg /getactivescheme | Out-String) -match '(?i)Ultimate Performance|Максимальная производительность|e9a42b02-d5df-448d-aa00-03f14749eb61'

#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"

# powercfg пишет ошибки в stderr; при ErrorActionPreference=Stop перенаправление
# 2>&1 обрывает скрипт до проверки $LASTEXITCODE (см. 07_high_performance).
function Invoke-Powercfg {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$PcArgs)
    $prev = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $raw = & powercfg @PcArgs 2>&1
        return [PSCustomObject]@{ Code = $LASTEXITCODE; Text = (($raw | Out-String).Trim()) }
    } finally { $ErrorActionPreference = $prev }
}
function Get-Guid([string]$Text) {
    $m = [regex]::Matches($Text, '(?i)[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}')
    if ($m.Count -eq 0) { return '' }
    return $m[$m.Count - 1].Value.ToLowerInvariant()
}

try {
    # Ноутбук: схема держит процессор на максимуме и садит батарею - не включаем.
    $bat = @(Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue)
    if ($bat.Count -gt 0) {
        Write-Output "[X] Это ноутбук (есть батарея). Для него есть твик «Схема питания «Высокая производительность»»."
        exit 1
    }
    $tpl = 'e9a42b02-d5df-448d-aa00-03f14749eb61'
    $prev = Get-Guid (Invoke-Powercfg /getactivescheme).Text

    # Своя копия уже есть (твик применяли раньше) - включаем её, новую не плодим.
    $guid = ''
    foreach ($line in (Invoke-Powercfg /list).Text -split "`n") {
        if ($line -match '(?i)Ultimate Performance|Максимальная производительность') { $g = Get-Guid $line; if ($g) { $guid = $g; break } }
    }
    $created = ''
    if (-not $guid) {
        $dup = Invoke-Powercfg -duplicatescheme $tpl
        $guid = Get-Guid $dup.Text
        if ($dup.Code -ne 0 -or -not $guid -or $guid -eq $tpl) {
            Write-Output ("[X] Windows не дала создать схему (часто так на ПК с «современным ждущим режимом»): " + $dup.Text)
            exit 1
        }
        $created = $guid
    }
    $r = Invoke-Powercfg /setactive $guid
    if ($r.Code -ne 0) { throw ("powercfg /setactive: " + $r.Text) }

    # Как было: какая схема была включена и какую копию создали мы - для отката.
    $prevSaved = ''
    try {
        $dir = Join-Path $env:ProgramData 'PotatoPC\backups'
        if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
        $old = @(Get-ChildItem -LiteralPath $dir -Filter 'ultimatepower-*.json' -File -ErrorAction SilentlyContinue)
        if ($old.Count -eq 0 -and $prev -and $prev -ne $guid) {
            $f = Join-Path $dir ('ultimatepower-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.json')
            ConvertTo-Json -InputObject ([ordered]@{ Previous = $prev; Created = $created }) | Out-File -LiteralPath $f -Encoding UTF8 -Force
            $prevSaved = $f
        }
    } catch { Write-Output ("[!] Снимок не сохранён: " + $_.Exception.Message) }
    if ($prevSaved) { Write-Output ("[*] Как было - сохранено: " + $prevSaved) }
    Write-Output "[OK] Включена схема «Максимальная производительность»."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
