# NAME: Запретить переустановку Outlook и Dev Home
# DESC: Windows сама ставит новый Outlook и Dev Home после обновлений - даже если их удалили. Убираем эти задания установки (способ из документации Microsoft). Где заданий нет - ничего не меняется
# TAGS: 1
# ICON: ban
# PRESET: potato,office,game
# CHECK: -not (Test-Path 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\Orchestrator\UScheduler_Oobe\OutlookUpdate') -and -not (Test-Path 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\Orchestrator\UScheduler_Oobe\DevHomeUpdate')

#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"
try {
    $dir = Join-Path $env:ProgramData 'PotatoPC\backups'
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $keys = @()
    foreach ($root in 'UScheduler_Oobe', 'UScheduler') {
        foreach ($name in 'OutlookUpdate', 'DevHomeUpdate') { $keys += ('SOFTWARE\Microsoft\WindowsUpdate\Orchestrator\' + $root + '\' + $name) }
    }
    $n = 0
    foreach ($k in $keys) {
        if (-not (Test-Path -LiteralPath ('HKLM:\' + $k))) { continue }
        # Как было - .reg-файлом: откат вернёт задание установки обратно.
        $f = Join-Path $dir ('appreinstall-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + ($k -replace '^.*\\Orchestrator\\', '' -replace '\\', '_') + '.reg')
        $prev = $ErrorActionPreference; $ErrorActionPreference = "Continue"
        & reg.exe export ('HKLM\' + $k) $f /y 2>&1 | Out-Null
        $code = $LASTEXITCODE
        $ErrorActionPreference = $prev
        if ($code -ne 0) { throw ("не удалось сохранить " + $k) }
        Remove-Item -LiteralPath ('HKLM:\' + $k) -Recurse -Force
        Write-Output ("[*] Убрано задание установки: " + ($k -replace '^.*\\', ''))
        $n++
    }
    if ($n -eq 0) { Write-Output "[=] Заданий переустановки нет - Windows ничего не поставит сама." }
    Write-Output "[OK] Outlook и Dev Home больше не устанавливаются сами."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
