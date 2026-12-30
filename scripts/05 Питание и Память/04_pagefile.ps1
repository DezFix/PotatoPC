# NAME: Файл подкачки pagefile.sys (если мало RAM)
# DESC: Сразу выделяет 4–12 ГБ на C: по размеру RAM и разрешает файлу расти дальше (до 12–24 ГБ). Лечит вылеты «не хватает памяти». Нужна перезагрузка
# TAGS: 2
# ICON: 💾
# PRESET: potato
# CHECK: @(Get-CimInstance Win32_PageFileSetting -ErrorAction Stop | Where-Object { $_.Name -ieq 'C:\pagefile.sys' -and $_.InitialSize -ge 4096 -and $_.MaximumSize -gt $_.InitialSize }).Count -gt 0

#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"
try {
    $cs = Get-CimInstance Win32_ComputerSystem
    $ramGB = [math]::Round($cs.TotalPhysicalMemory / 1GB, 1)
    Write-Output ("[*] RAM: " + $ramGB + " ГБ")

    # Уже так? ничего не делаем. Проверка идёт ДО расчёта и проверки места: на
    # забитом C: раньше готовый правильный pagefile всё равно давал "✗ Ошибка".
    $oldAutomatic = [bool]$cs.AutomaticManagedPagefile
    $cur = @(Get-CimInstance Win32_PageFileSetting -ErrorAction Stop | Where-Object { $_.Name -ieq 'C:\pagefile.sys' })
    $cur = if ($cur.Count -gt 0) { $cur[0] } else { $null }

    $ramMB = [int]($cs.TotalPhysicalMemory / 1MB)
    if ($ramMB -le 4096) { $SizeMB = 4096 }
    elseif ($ramMB -le 8192) { $SizeMB = 6144 }
    # Дальше растём с RAM: раньше тут стояло 4096, то есть на 32 ГБ получалось
    # меньше подкачки, чем на 6 ГБ - вопреки и DESC, и смыслу скрипта.
    else { $SizeMB = [math]::Min(12288, ([int]($ramMB / 2 / 1024) * 1024)) }

    # Потолок выше начального размера: с жёстким пределом на 4 ГБ RAM программы падали
    # раньше, чем с автоматическим файлом Windows, который умеет расти.
    $MaxMB = [math]::Max($SizeMB * 2, [math]::Min(24576, $ramMB * 3))
    if ($cur -and [int]$cur.InitialSize -eq $SizeMB -and [int]$cur.MaximumSize -eq $MaxMB) {
        Write-Output "[=] Уже настроено, ничего не меняю."
        exit 0
    }

    # Снимок ДО изменения. Раньше скрипт просто переписывал размеры, а откат
    # 04_undo_power ставил системный авто-режим: ручные настройки пользователя
    # терялись безвозвратно. Теперь 04_undo_power читает этот файл.
    $backupDir = Join-Path $env:ProgramData 'PotatoPC\backups'
    $backupPath = $null
    try {
        if (-not (Test-Path -LiteralPath $backupDir)) { New-Item -ItemType Directory -Path $backupDir -Force | Out-Null }
        $all = @(Get-CimInstance Win32_PageFileSetting -ErrorAction SilentlyContinue | ForEach-Object {
            @{ Name = [string]$_.Name; InitialSize = [uint32]$_.InitialSize; MaximumSize = [uint32]$_.MaximumSize }
        })
        $backupPath = Join-Path $backupDir ("pagefile-" + (Get-Date -Format 'yyyyMMdd-HHmmss') + ".json")
        @{ Time = (Get-Date -Format 's'); Automatic = $oldAutomatic; Entries = $all } |
            ConvertTo-Json -Depth 4 | Out-File -LiteralPath $backupPath -Encoding UTF8 -Force
        Write-Output ("[*] Исходные настройки сохранены: " + $backupPath)
    } catch {
        Write-Output ("[!] Не удалось сохранить исходные настройки pagefile: " + $_.Exception.Message)
    }

    $disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"
    $freeMB = [int]($disk.FreeSpace / 1MB)
    if ($freeMB -lt ($SizeMB + 10240)) {
        Write-Output ("[X] Мало места на C: свободно " + $freeMB + " МБ, надо " + ($SizeMB + 10240))
        exit 1
    }
    Write-Output ("[*] Ставлю файл подкачки: " + $SizeMB + " МБ, при нехватке вырастет до " + $MaxMB + " МБ")

    try {
        if ($oldAutomatic) {
            Set-CimInstance -InputObject $cs -Property @{ AutomaticManagedPagefile = $false } -ErrorAction Stop
        }
        if ($cur) {
            Set-CimInstance -InputObject $cur -Property @{ InitialSize = [uint32]$SizeMB; MaximumSize = [uint32]$MaxMB } -ErrorAction Stop
        } else {
            New-CimInstance -ClassName Win32_PageFileSetting -Property @{ Name = "C:\pagefile.sys"; InitialSize = [uint32]$SizeMB; MaximumSize = [uint32]$MaxMB } -ErrorAction Stop | Out-Null
        }
        $after = @(Get-CimInstance Win32_PageFileSetting -ErrorAction Stop | Where-Object { $_.Name -ieq 'C:\pagefile.sys' })
        if ($after.Count -ne 1 -or [int]$after[0].InitialSize -ne $SizeMB -or [int]$after[0].MaximumSize -ne $MaxMB) {
            throw "CIM не подтвердил настройки pagefile"
        }
    } catch {
        $failure = $_
        $restoreErrors = @()
        try {
            if ($oldAutomatic) {
                Set-CimInstance -InputObject $cs -Property @{ AutomaticManagedPagefile = $true } -ErrorAction Stop
            } else {
                $now = @(Get-CimInstance Win32_PageFileSetting -ErrorAction Stop)
                $current = @($now | Where-Object { $_.Name -ieq 'C:\pagefile.sys' })
                if ($cur) {
                    if ($current.Count -gt 0) {
                        Set-CimInstance -InputObject $current[0] -Property @{ InitialSize = [uint32]$cur.InitialSize; MaximumSize = [uint32]$cur.MaximumSize } -ErrorAction Stop
                    } else {
                        New-CimInstance -ClassName Win32_PageFileSetting -Property @{ Name = "C:\pagefile.sys"; InitialSize = [uint32]$cur.InitialSize; MaximumSize = [uint32]$cur.MaximumSize } -ErrorAction Stop | Out-Null
                    }
                } else {
                    foreach ($item in $current) { Remove-CimInstance -InputObject $item -ErrorAction Stop }
                }
            }
        } catch {
            $restoreErrors += [string]$_
        }
        if ($restoreErrors.Count -gt 0) {
            throw ("Настройка pagefile не применена; откат не удался: " + ($restoreErrors -join "; ") + "; исходная ошибка: " + [string]$failure)
        }
        throw $failure
    }
    Write-Output "[OK] Готово. Перезагрузись чтобы применилось."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
