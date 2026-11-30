# NAME: Откат: Перезагрузки для обновлений как было
# DESC: Возвращает активные часы и правила перезагрузки Центра обновления как было до PotatoPC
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
    $snap = Get-FirstSnapshot 'wureboot'
    if ($snap) { Restore-RegState $snap; Write-Output "[*] Возвращено как было до PotatoPC." }
    else {
        $ux = "HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings"
        Del-Prop "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU" 'NoAutoRebootWithLoggedOnUsers'
        Set-Reg $ux 'SmartActiveHoursState' 1
        foreach ($n in 'ActiveHoursStart','ActiveHoursEnd','IsContinuousInnovationOptedIn') { Del-Prop $ux $n }
        Write-Output "[*] Снимка нет - ставлю заводские значения (активные часы Windows подбирает сама)."
    }
    Clear-Snapshots 'wureboot'
    Write-Output "[OK] Готово."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
