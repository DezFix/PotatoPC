# NAME: Запрет фоновой работы магазинных приложений (UWP)
# DESC: Приложения из Магазина не работают в фоне: меньше занято памяти и процессора. Их уведомления могут приходить, только пока они открыты. Обычные .exe не трогает. Windows 10 - настройкой, Windows 11 - политикой (общей настройки там больше нет). После перезахода
# TAGS: 1
# ICON: ✋
# PRESET: potato,office,game
# CHECK: if ([Environment]::OSVersion.Version.Build -ge 22000) { Test-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy' 'LetAppsRunInBackground' 2 } else { Test-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications' 'GlobalUserDisabled' 1 }
#Requires -RunAsAdministrator

$ErrorActionPreference = "Stop"
try {
    $a = "HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications"
    if (-not (Test-Path $a)) { New-Item -Path $a -Force | Out-Null }
    Set-ItemProperty -Path $a -Name "GlobalUserDisabled" -Value 1 -Type DWord -Force

    $s = "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search"
    if (-not (Test-Path $s)) { New-Item -Path $s -Force | Out-Null }
    Set-ItemProperty -Path $s -Name "BackgroundAppGlobalToggle" -Value 0 -Type DWord -Force

    if ([Environment]::OSVersion.Version.Build -ge 22000) {
        # Windows 11 не смотрит на общий переключатель выше. 2 = запретить всем приложениям Магазина.
        $w = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy"
        if (-not (Test-Path $w)) { New-Item -Path $w -Force | Out-Null }
        Set-ItemProperty -LiteralPath $w -Name "LetAppsRunInBackground" -Value 2 -Type DWord -Force
        if ([int](Get-ItemProperty -LiteralPath $w -Name "LetAppsRunInBackground" -ErrorAction Stop).LetAppsRunInBackground -ne 2) { throw "LetAppsRunInBackground не записался" }
    }
    # Скрипт меняет только разрешение на фоновый запуск. Уже работающие UWP
    # продолжают работать до перезахода - обещать "не висят в фоне" сразу
    # было неправдой.
    Write-Output "[OK] Фоновый запуск UWP запрещён. Перезайди в систему, чтобы уже запущенные закрылись."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
