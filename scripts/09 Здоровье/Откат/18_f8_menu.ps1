# NAME: Откат: Без меню F8
# DESC: Возвращает обычную загрузку Windows без меню F8
# TAGS: 1
# ICON: undo

#Requires -RunAsAdministrator
# Continue: при Stop перенаправление 2>&1 у нативной команды обрывает скрипт до проверки $LASTEXITCODE.
$ErrorActionPreference = "Continue"

try {
    $bcd = Join-Path $env:WINDIR 'System32\bcdedit.exe'
    $out = & $bcd /set '{current}' bootmenupolicy Standard 2>&1 | Out-String
    if ($LASTEXITCODE -ne 0) { throw ("bcdedit: " + $out.Trim()) }
    Write-Output "[OK] Меню F8 выключено."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
