# NAME: Блокировать опасные сайты во всех программах
# DESC: Защита сети в Защитнике Windows: фишинговые и заражённые адреса не откроются ни в одном браузере и ни в одной программе, а не только в Edge. Нужны Windows Pro или Enterprise и облачная защита. С другим антивирусом не работает
# TAGS: 1
# ICON: globe
# PRESET: office
# CHECK: (Get-MpPreference -ErrorAction Stop).EnableNetworkProtection -eq 1

#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"
try {
    $pref = Get-MpPreference -ErrorAction Stop
    $status = Get-MpComputerStatus -ErrorAction Stop
    if (-not $status.AntivirusEnabled -or [string]$status.AMRunningMode -match '(?i)passive') {
        Write-Output "[=] Защитник Windows не основной антивирус (вероятно, стоит другой). Ничего не менял."
        exit 0
    }
    if ([int]$pref.EnableNetworkProtection -eq 1) { Write-Output "[=] Защита сети уже включена."; exit 0 }
    # Без этих трёх защита сети числится включённой, но ничего не блокирует.
    $need = @()
    if (-not $status.RealTimeProtectionEnabled) { $need += 'защита в реальном времени' }
    if (-not $status.BehaviorMonitorEnabled) { $need += 'наблюдение за поведением' }
    if ([int]$pref.MAPSReporting -eq 0) { $need += 'облачная защита' }
    if ($need.Count -gt 0) {
        Write-Output ("[X] В Защитнике выключено: " + ($need -join ', ') + ". Включите в «Безопасности Windows» и примените твик снова.")
        exit 1
    }
    $edition = ''
    try { $edition = [string](Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').EditionID } catch {}
    if ($edition -match '(?i)^Core') { Write-Output "[!] Редакция Home: Microsoft обещает работу только в Pro и Enterprise." }
    $dir = Join-Path $env:ProgramData 'PotatoPC\backups'
    try {
        if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
        @{ Time = (Get-Date -Format 's'); EnableNetworkProtection = [int]$pref.EnableNetworkProtection } | ConvertTo-Json |
            Out-File -LiteralPath (Join-Path $dir ('netprotect-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.json')) -Encoding UTF8 -Force
    } catch { Write-Output ("[!] Снимок не сохранён: " + $_.Exception.Message) }
    Set-MpPreference -EnableNetworkProtection Enabled -ErrorAction Stop
    if ([int](Get-MpPreference).EnableNetworkProtection -ne 1) { throw "настройка не применилась (возможно, Защитником управляет организация)" }
    Write-Output "[OK] Опасные сайты блокируются во всех программах."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
