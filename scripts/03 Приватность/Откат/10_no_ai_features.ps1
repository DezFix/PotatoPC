# NAME: Откат: Вернуть ИИ-функции
# DESC: Снимает политики: Click to Do, ИИ-агент в «Параметрах» и ИИ в Paint и Блокноте снова доступны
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
    $snap = Get-FirstSnapshot 'aifeatures'
    if ($snap) { Restore-RegState $snap; Write-Output "[*] Возвращено как было до PotatoPC." }
    else {
        Del-Prop "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI" 'DisableClickToDo'
        Del-Prop "HKCU:\Software\Policies\Microsoft\Windows\WindowsAI" 'DisableClickToDo'
        foreach ($n in 'DisableCocreator','DisableImageCreator','DisableGenerativeFill') { Del-Prop "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint" $n }
        Del-Prop "HKLM:\SOFTWARE\Policies\WindowsNotepad" 'DisableAIFeatures'
        Write-Output "[*] Снимка нет - снимаю политики."
    }
    # В снимках старых версий этого параметра нет.
    if (@($snap | Where-Object { $_.Name -eq 'DisableSettingsAgent' }).Count -eq 0) { Del-Prop "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI" 'DisableSettingsAgent' }
    Clear-Snapshots 'aifeatures'
    Write-Output "[OK] Готово. Click to Do вернётся после перезагрузки."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
