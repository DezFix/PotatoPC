# NAME: Откат: Без ежедневной копии реестра
# DESC: Убирает ежедневную задачу PotatoPC и возвращает поведение Windows по умолчанию. Уже сделанная копия остаётся
# TAGS: 1
# ICON: undo

#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"

try {
    try { Unregister-ScheduledTask -TaskPath '\PotatoPC\' -TaskName 'RegistryBackup' -Confirm:$false -ErrorAction Stop; Write-Output "[*] Задача удалена." } catch {}
    try { Remove-ItemProperty -LiteralPath "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Configuration Manager" -Name 'EnablePeriodicBackup' -Force -ErrorAction Stop } catch {}
    Write-Output "[OK] Резервная копия реестра выключена."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
