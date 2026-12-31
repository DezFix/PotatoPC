# NAME: Откат: Вернуть ИИ-службу Windows
# DESC: Возвращает службе WSAIFabricSvc прежний режим запуска
# TAGS: 1
# ICON: undo

#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"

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
try {
    $name = 'WSAIFabricSvc'
    if (-not (Get-Service -Name $name -ErrorAction SilentlyContinue)) { Write-Output "[=] ИИ-службы в этой Windows нет."; exit 0 }
    $mode = 'Automatic'; $delayed = 0
    $snap = @(Get-FirstSnapshot 'aiservice')[0]
    if ($snap) {
        if ([int]$snap.Start -eq 3) { $mode = 'Manual' }
        $delayed = [int]$snap.Delayed
    }
    Set-Service -Name $name -StartupType $mode -ErrorAction Stop
    if ($delayed -eq 1) { Set-ItemProperty -LiteralPath ('HKLM:\SYSTEM\CurrentControlSet\Services\' + $name) -Name 'DelayedAutostart' -Value 1 -Type DWord -Force }
    Clear-Snapshots 'aiservice'
    Write-Output ("[OK] Режим запуска службы возвращён: " + $mode + ". Заработает после перезагрузки.")
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
