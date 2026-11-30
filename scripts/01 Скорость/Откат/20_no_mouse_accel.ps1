# NAME: Откат: Вернуть ускорение мыши
# DESC: Возвращает «Повышенную точность установки указателя» как было до PotatoPC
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
    $k = "HKCU:\Control Panel\Mouse"
    $snap = Get-FirstSnapshot 'mouseaccel'
    if ($snap) { Restore-RegState $snap; Write-Output "[*] Возвращено как было до PotatoPC." }
    else {
        Set-Reg $k 'MouseSpeed' '1' 'String'
        Set-Reg $k 'MouseThreshold1' '6' 'String'
        Set-Reg $k 'MouseThreshold2' '10' 'String'
        Write-Output "[*] Снимка нет - ставлю заводские значения."
    }
    Clear-Snapshots 'mouseaccel'
    try {
        $p = Get-ItemProperty -LiteralPath $k
        $v = [int[]]([int]$p.MouseThreshold1, [int]$p.MouseThreshold2, [int]$p.MouseSpeed)
        Add-Type -Namespace PotatoPC -Name MouseApi -MemberDefinition '[DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint action, uint param, int[] vparam, uint flags);'
        [void][PotatoPC.MouseApi]::SystemParametersInfo(0x0004, 0, $v, 3)
    } catch { Write-Output "[!] В текущем сеансе не применилось - сработает после перезахода." }
    Write-Output "[OK] Готово."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
