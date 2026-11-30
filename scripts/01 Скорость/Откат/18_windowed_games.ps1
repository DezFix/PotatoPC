# NAME: Откат: Оптимизация оконных игр как было
# DESC: Возвращает настройку графики для оконных игр как было до PotatoPC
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
    $k = "HKCU:\Software\Microsoft\DirectX\UserGpuPreferences"
    $n = "DirectXUserGlobalSettings"
    $snap = Get-FirstSnapshot 'dxwindowed'
    if ($snap) { Restore-RegState $snap; Write-Output "[*] Возвращено как было до PotatoPC." }
    else {
        # Снимка нет - убираем только свой параметр, остальные настройки графики оставляем.
        $cur = ''
        try { $cur = [string](Get-ItemProperty -LiteralPath $k -Name $n -ErrorAction Stop).$n } catch {}
        $rest = @($cur -split ';' | Where-Object { $_.Trim() -and $_ -notmatch '^\s*SwapEffectUpgradeEnable\s*=' })
        if ($rest.Count -gt 0) { Set-Reg $k $n (($rest -join ';') + ';') 'String' } else { Del-Prop $k $n }
        Write-Output "[*] Снимка нет - убрал только параметр PotatoPC."
    }
    Clear-Snapshots 'dxwindowed'
    Write-Output "[OK] Готово. Перезапусти игры."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
