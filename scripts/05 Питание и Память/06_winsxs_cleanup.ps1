# NAME: Чистка WinSxS через DISM (освободить гигабайты)
# DESC: Команда DISM StartComponentCleanup: удаляет старые копии компонентов Windows. Идёт 10–30 мин, НЕ прерывать и не выключать ПК!
# TAGS: 2
# ICON: 🧰
# PRESET: potato,office
# TIMEOUT: 2400

#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"
try {
    Write-Output "[*] Запускаю DISM-чистку (долго, жди)..."
    # DISM пишет ошибки в stderr: при 'Stop' это оборвало бы скрипт раньше проверки кода.
    $ErrorActionPreference = "Continue"
    $out = & dism /Online /Cleanup-Image /StartComponentCleanup 2>&1
    $code = $LASTEXITCODE
    $ErrorActionPreference = "Stop"
    $text = ($out | Out-String)
    # DISM отдаёт прогресс через CR без LF: в лог улетала одна строка в
    # несколько килобайт. Разбиваем на нормальные строки.
    Write-Output ($text -replace "`r", "`n")
    if ($code -notin @(0, 3010)) { throw ("DISM: код " + $code + "; " + $text.Trim()) }
    if ($code -eq 3010) { Write-Output "[=] WinSxS почищен, требуется перезагрузка." }
    else { Write-Output "[OK] WinSxS почищен." }
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
