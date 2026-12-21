# NAME: Отключить виджеты и Новости (TaskbarDa + AllowNewsAndInterests)
# DESC: Выключает виджеты (Win11) и «Новости и интересы» (Win10) политикой и убирает кнопку с панели задач
# TAGS: 1
# ICON: 📰
# PRESET: potato,office,game
# CHECK: if ([Environment]::OSVersion.Version.Build -ge 22000) { Test-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' 'AllowNewsAndInterests' 0 } else { Test-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Feeds' 'EnableFeeds' 0 }

#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"
try {
    $a = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
    if (-not (Test-Path -LiteralPath $a)) { New-Item -Path $a -Force -ErrorAction Stop | Out-Null }
    try { Set-ItemProperty -LiteralPath $a -Name "TaskbarDa" -Value 0 -Type DWord -Force -ErrorAction Stop } catch {}

    # Главное - политика: кнопка TaskbarDa в Windows 11 защищена от записи, и её отказ - не ошибка.
    $win11 = [Environment]::OSVersion.Version.Build -ge 22000
    $d = if ($win11) { "HKLM:\SOFTWARE\Policies\Microsoft\Dsh" } else { "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Feeds" }
    $n = if ($win11) { "AllowNewsAndInterests" } else { "EnableFeeds" }
    if (-not (Test-Path -LiteralPath $d)) { New-Item -Path $d -Force -ErrorAction Stop | Out-Null }
    Set-ItemProperty -LiteralPath $d -Name $n -Value 0 -Type DWord -Force -ErrorAction Stop
    if ([int](Get-ItemProperty -LiteralPath $d -Name $n -ErrorAction Stop).$n -ne 0) { throw ("политика " + $n + " не записалась") }

    Write-Output "[OK] Виджеты и «Новости и интересы» отключены. Перезайди в систему."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
