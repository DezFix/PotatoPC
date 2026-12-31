# NAME: Приоритет для игр (MMCSS + графика)
# DESC: Настраивает Multimedia SystemProfile: отклик 10%, приоритет GPU=8. Современные игры этими настройками почти не пользуются, прироста FPS обычно нет, поэтому вне пресетов. Нужна перезагрузка
# TAGS: 2
# ICON: 🎮
# CHECK: Test-Reg 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games' 'Scheduling Category' 'High'

#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"
try {
    $k = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile"
    if (-not (Test-Path $k)) { New-Item -Path $k -Force | Out-Null }
    Set-ItemProperty -Path $k -Name "NoLazyMode" -Value 1 -Type DWord -Force
    Set-ItemProperty -Path $k -Name "NetworkThrottlingIndex" -Value 0xFFFFFFFF -Type DWord -Force
    Set-ItemProperty -Path $k -Name "SystemResponsiveness" -Value 10 -Type DWord -Force

    $g = "$k\Tasks\Games"
    if (-not (Test-Path $g)) { New-Item -Path $g -Force | Out-Null }
    Set-ItemProperty -Path $g -Name "GPU Priority" -Value 8 -Type DWord -Force
    Set-ItemProperty -Path $g -Name "Priority" -Value 2 -Type DWord -Force
    Set-ItemProperty -Path $g -Name "Scheduling Category" -Value "High" -Type String -Force

    Write-Output "[OK] Игровой приоритет включен. Нужна перезагрузка."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
