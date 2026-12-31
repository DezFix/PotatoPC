# NAME: Откат: Вернуть предложения Windows
# DESC: Возвращает экран «Давайте завершим настройку», рекомендации в Параметрах и значок Spotlight - как было до PotatoPC
# TAGS: 1
# ICON: undo

#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"

function Set-Reg($Path, $Name, $Value, $Type = "DWord") {
    if (-not (Test-Path -LiteralPath $Path)) { New-Item -Path $Path -Force | Out-Null }
    Set-ItemProperty -LiteralPath $Path -Name $Name -Value $Value -Type $Type -Force
}
function Del-Prop($Path, $Name) {
    try { Remove-ItemProperty -LiteralPath $Path -Name $Name -Force -ErrorAction Stop } catch {}
}
function Get-FirstSnapshot([string]$Kind) {
    $dir = Join-Path $env:ProgramData 'PotatoPC\backups'
    $f = @(Get-ChildItem -LiteralPath $dir -Filter ($Kind + '-*.json') -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime | Select-Object -First 1)
    if ($f.Count -eq 0) { return $null }
    try { return (Get-Content -LiteralPath $f[0].FullName -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop) } catch { return $null }
}
function Clear-Snapshots([string]$Kind) {
    $dir = Join-Path $env:ProgramData 'PotatoPC\backups'
    Get-ChildItem -LiteralPath $dir -Filter ($Kind + '-*.json') -File -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
}
function Restore-RegState($State) {
    # Снимок твика: значение было - пишем его обратно, не было - удаляем.
    foreach ($s in @($State)) {
        if (-not $s -or -not $s.Path) { continue }
        if ($s.Exists) { Set-Reg $s.Path $s.Name $s.Value $s.Kind } else { Del-Prop $s.Path $s.Name }
    }
}
try {
    $snap = Get-FirstSnapshot 'nags'
    if ($snap) { Restore-RegState $snap; Write-Output "[*] Возвращено как было до PotatoPC." }
    else {
        $cdm = "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"
        $cc = "HKCU:\Software\Policies\Microsoft\Windows\CloudContent"
        Del-Prop "HKCU:\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement" 'ScoobeSystemSettingEnabled'
        foreach ($n in 'SubscribedContent-310093Enabled','SubscribedContent-338393Enabled','SubscribedContent-353694Enabled','SubscribedContent-353696Enabled') { Del-Prop $cdm $n }
        Del-Prop $cc 'DisableSpotlightCollectionOnDesktop'
        Del-Prop $cc 'DisableTailoredExperiencesWithDiagnosticData'
        Del-Prop "HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy" 'TailoredExperiencesWithDiagnosticDataEnabled'
        Write-Output "[*] Снимка нет - ставлю заводские значения."
    }
    # В снимках старых версий этого параметра нет.
    if (@($snap | Where-Object { $_.Name -eq 'EnableAccountNotifications' }).Count -eq 0) { Del-Prop "HKCU:\Software\Microsoft\Windows\CurrentVersion\SystemSettings\AccountNotifications" 'EnableAccountNotifications' }
    Clear-Snapshots 'nags'
    Write-Output "[OK] Готово. Полностью - после перезахода в систему."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
