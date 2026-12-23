# NAME: Меню F8 при загрузке
# DESC: Если часто нажимать F8 сразу после включения, появится меню: безопасный режим, безопасный режим с сетью, отладка. Помогает, когда Windows перестала загружаться. Срабатывает при перезагрузке; после «Завершения работы» мешает быстрый запуск
# ICON: power
# RUN: Включить
# CHECK: (& (Join-Path $env:WINDIR 'System32\bcdedit.exe') /enum '{current}' | Out-String) -match '(?im)^bootmenupolicy\s+Legacy'

#Requires -RunAsAdministrator
# Continue: при Stop перенаправление 2>&1 у нативной команды обрывает скрипт до проверки $LASTEXITCODE.
$ErrorActionPreference = "Continue"

try {
    $bcd = Join-Path $env:WINDIR 'System32\bcdedit.exe'
    $out = & $bcd /set '{current}' bootmenupolicy Legacy 2>&1 | Out-String
    if ($LASTEXITCODE -ne 0) { throw ("bcdedit: " + $out.Trim()) }
    Write-Output "[OK] Меню F8 включено. Проверить: перезагрузите ПК и нажимайте F8 до появления логотипа Windows."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
