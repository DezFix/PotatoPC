# NAME: Удалить компоненты для старых игр
# DESC: Отключает .NET Framework 3.5 и DirectPlay
# ICON: undo
# TIMEOUT: 1200

#Requires -RunAsAdministrator
# Continue: при Stop перенаправление 2>&1 у нативной команды обрывает скрипт до проверки $LASTEXITCODE.
$ErrorActionPreference = "Continue"

try {
    $dism = Join-Path $env:WINDIR 'System32\dism.exe'
    foreach ($f in @('DirectPlay', 'NetFx3')) {
        $out = & $dism /Online /Disable-Feature /FeatureName:$f /NoRestart /Quiet 2>&1 | Out-String
        if ($LASTEXITCODE -ne 0 -and $LASTEXITCODE -ne 3010) { Write-Output ("[!] " + $f + ": код " + $LASTEXITCODE) }
    }
    Write-Output "[OK] Компоненты отключены. Окончательно - после перезагрузки."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
