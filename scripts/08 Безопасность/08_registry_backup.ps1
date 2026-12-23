# NAME: Резервная копия реестра каждый день
# DESC: С 2018 года Windows перестала сама сохранять копию реестра (папка RegBack пустая). Возвращает это и добавляет ежедневную копию в 12:30. Если реестр повредится и Windows не загрузится, его можно будет восстановить из копии
# TAGS: 1
# ICON: save
# PRESET: office,game
# TIMEOUT: 600
# CHECK: (Test-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Configuration Manager' 'EnablePeriodicBackup' 1) -and [bool](Get-ScheduledTask -TaskPath '\PotatoPC\' -TaskName 'RegistryBackup' -ErrorAction SilentlyContinue)

#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"

try {
    $cm = "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Configuration Manager"
    if (-not (Test-Path -LiteralPath $cm)) { New-Item -Path $cm -Force | Out-Null }
    Set-ItemProperty -LiteralPath $cm -Name 'EnablePeriodicBackup' -Value 1 -Type DWord -Force
    Write-Output "[*] Windows снова делает копию реестра (папка C:\Windows\System32\config\RegBack)."

    # Своя задача раз в день запускает встроенную задачу Windows RegIdleBackup:
    # сама по себе она срабатывает только в простое и раз в ~10 дней.
    $schtasks = Join-Path $env:WINDIR 'System32\schtasks.exe'
    $action = New-ScheduledTaskAction -Execute $schtasks -Argument '/run /tn "\Microsoft\Windows\Registry\RegIdleBackup"'
    $trigger = New-ScheduledTaskTrigger -Daily -At '12:30'
    $settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 30)
    $principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
    Register-ScheduledTask -TaskPath '\PotatoPC\' -TaskName 'RegistryBackup' -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Description 'PotatoPC: ежедневная резервная копия реестра (RegBack)' -Force | Out-Null
    Write-Output "[*] Добавлена ежедневная задача в 12:30 (если ПК выключен - при следующем включении)."

    # Первая копия - прямо сейчас.
    try {
        Start-ScheduledTask -TaskPath '\Microsoft\Windows\Registry\' -TaskName 'RegIdleBackup' -ErrorAction Stop
        Write-Output "[*] Первая копия запущена."
    } catch { Write-Output ("[!] Первая копия не запустилась сейчас, сделается по расписанию: " + $_.Exception.Message) }
    Write-Output "[OK] Резервная копия реестра включена."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
