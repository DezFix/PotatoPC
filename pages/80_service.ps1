# PAGE: service
# TITLE: Обслуживание
# ICON: wrench
# ORDER: 80

$script:SvUi = $null

function Get-RepairTools {
    # Reboot - после починки нужна перезагрузка, Long - идёт долго.
    return @(
        @{ Id = 'sound'; Title = 'Починить звук'; Desc = 'Запускает службы звука, включает отключённое устройство, перезапускает драйвер с ошибкой, снимает «без звука» и нулевую громкость'; Icon = 'sound' }
        @{ Id = 'sfcdism'; Title = 'Проверить и починить системные файлы'; Desc = 'DISM восстанавливает хранилище компонентов, затем SFC чинит файлы Windows'; Icon = 'shield'; Long = $true }
        @{ Id = 'chkdsk'; Title = 'Проверить диск ' + $env:SystemDrive; Desc = 'Поиск ошибок файловой системы без перезагрузки (chkdsk /scan)'; Icon = 'disk' }
        @{ Id = 'chkdskboot'; Title = 'Исправить диск при перезагрузке'; Desc = 'Если проверка нашла ошибки: исправление выполнится при следующем включении'; Icon = 'power'; Reboot = $true }
        @{ Id = 'net'; Title = 'Сбросить настройки сети'; Desc = 'Winsock, TCP/IP и кэш DNS - когда интернет «есть, но не работает»'; Icon = 'network'; Reboot = $true }
        @{ Id = 'wurestore'; Title = 'Вернуть вырезанный Центр обновления'; Desc = 'Когда обновления «вырезали» сборкой или оптимизатором: снимает политики и вечную паузу, разблокирует hosts, брандмауэр и запуск программ обновления, возвращает службы (удалённые создаёт заново), сбрасывает кэш. Копия реестра - в «Истории»'; Icon = 'refresh'; Reboot = $true }
        @{ Id = 'wu'; Title = 'Починить Центр обновления'; Desc = 'Останавливает службы обновления и пересоздаёт их кэш (SoftwareDistribution, catroot2)'; Icon = 'refresh' }
        @{ Id = 'icons'; Title = 'Пересоздать кэш значков'; Desc = 'Когда у ярлыков пустые или чужие значки. Проводник перезапустится'; Icon = 'folder' }
        @{ Id = 'store'; Title = 'Сбросить кэш Microsoft Store'; Desc = 'Когда Магазин не открывается или не скачивает'; Icon = 'box' }
        @{ Id = 'time'; Title = 'Синхронизировать часы'; Desc = 'Когда время уплывает или сайты пишут «сертификат недействителен»: перезапускает службу времени и сверяет часы с сервером'; Icon = 'clock' }
        @{ Id = 'print'; Title = 'Очистить зависшую очередь печати'; Desc = 'Когда документ застрял и принтер ничего не печатает: перезапускает диспетчер печати и удаляет зависшие задания'; Icon = 'file' }
        @{ Id = 'devices'; Title = 'Перезапустить устройства с ошибками'; Desc = 'Всё, что в Диспетчере устройств с жёлтым знаком: выключает и включает заново'; Icon = 'chip' }
        @{ Id = 'winget'; Title = 'Починить winget'; Desc = 'Когда установка и обновление программ на вкладке «Программы» пишут об ошибке: сбрасывает источники winget, а если не помогло - переустанавливает его с официального GitHub Microsoft'; Icon = 'box' }
    )
}

function Get-ClassicPanels {
    $sys = Join-Path $env:WINDIR 'System32'
    return @(
        @{ Id = 'control'; Title = 'Панель управления'; Cmd = 'control.exe'; File = (Join-Path $sys 'control.exe'); Args = '' }
        @{ Id = 'appwiz'; Title = 'Программы и компоненты'; Cmd = 'appwiz.cpl'; File = (Join-Path $sys 'control.exe'); Args = 'appwiz.cpl' }
        @{ Id = 'features'; Title = 'Компоненты Windows'; Cmd = 'optionalfeatures.exe'; File = (Join-Path $sys 'OptionalFeatures.exe'); Args = '' }
        @{ Id = 'ncpa'; Title = 'Сетевые подключения'; Cmd = 'ncpa.cpl'; File = (Join-Path $sys 'control.exe'); Args = 'ncpa.cpl' }
        @{ Id = 'sysdm'; Title = 'Свойства системы'; Cmd = 'sysdm.cpl'; File = (Join-Path $sys 'control.exe'); Args = 'sysdm.cpl' }
        @{ Id = 'power'; Title = 'Электропитание'; Cmd = 'powercfg.cpl'; File = (Join-Path $sys 'control.exe'); Args = 'powercfg.cpl' }
        @{ Id = 'sound'; Title = 'Звук'; Cmd = 'mmsys.cpl'; File = (Join-Path $sys 'control.exe'); Args = 'mmsys.cpl' }
        @{ Id = 'mouse'; Title = 'Мышь'; Cmd = 'main.cpl'; File = (Join-Path $sys 'control.exe'); Args = 'main.cpl' }
        @{ Id = 'printers'; Title = 'Устройства и принтеры'; Cmd = 'control printers'; File = (Join-Path $sys 'control.exe'); Args = 'printers' }
        @{ Id = 'devmgmt'; Title = 'Диспетчер устройств'; Cmd = 'devmgmt.msc'; File = (Join-Path $sys 'mmc.exe'); Args = 'devmgmt.msc' }
        @{ Id = 'diskmgmt'; Title = 'Управление дисками'; Cmd = 'diskmgmt.msc'; File = (Join-Path $sys 'mmc.exe'); Args = 'diskmgmt.msc' }
        @{ Id = 'compmgmt'; Title = 'Управление компьютером'; Cmd = 'compmgmt.msc'; File = (Join-Path $sys 'mmc.exe'); Args = 'compmgmt.msc' }
        @{ Id = 'services'; Title = 'Службы'; Cmd = 'services.msc'; File = (Join-Path $sys 'mmc.exe'); Args = 'services.msc' }
        @{ Id = 'firewall'; Title = 'Брандмауэр'; Cmd = 'firewall.cpl'; File = (Join-Path $sys 'control.exe'); Args = 'firewall.cpl' }
        @{ Id = 'restore'; Title = 'Восстановление системы'; Cmd = 'rstrui.exe'; File = (Join-Path $sys 'rstrui.exe'); Args = '' }
        @{ Id = 'users'; Title = 'Учётные записи'; Cmd = 'netplwiz'; File = (Join-Path $sys 'Netplwiz.exe'); Args = '' }
        @{ Id = 'region'; Title = 'Язык и регион'; Cmd = 'intl.cpl'; File = (Join-Path $sys 'control.exe'); Args = 'intl.cpl' }
        @{ Id = 'datetime'; Title = 'Дата и время'; Cmd = 'timedate.cpl'; File = (Join-Path $sys 'control.exe'); Args = 'timedate.cpl' }
    )
}

function Open-ClassicPanel {
    param([string]$Id)
    $c = @(Get-ClassicPanels | Where-Object { $_.Id -eq $Id })[0]
    if (-not $c) { return }
    try {
        if ($c.Args) { Start-Process -FilePath $c.File -ArgumentList $c.Args -ErrorAction Stop } else { Start-Process -FilePath $c.File -ErrorAction Stop }
    } catch { Write-Log ('Не открылось «' + $c.Title + '»: ' + $_.Exception.Message) 'warn' }
}

function Initialize-PotatoAudio {
    if ('PotatoAudio' -as [type]) { return $true }
    try { Add-Type -TypeDefinition ([System.IO.File]::ReadAllText((Join-Path $AssetsFolder 'PotatoAudio.cs'), [System.Text.Encoding]::UTF8)) -ErrorAction Stop; return $true }
    catch { Write-Log ('Не удалось подключить управление громкостью: ' + $_.Exception.Message) 'warn'; return $false }
}

function Get-ProblemDevices {
    # Устройства с ошибкой в Диспетчере устройств. Отключённые пользователем (код 22) не считаем,
    # контроллеры дисков и системные устройства не трогаем - их перезапуск может уронить систему.
    param([string[]]$Classes = @())
    $skip = @('DiskDrive', 'SCSIAdapter', 'HDC', 'System', 'Processor', 'Computer', 'Volume', 'VolumeSnapshot', 'SoftwareDevice')
    $out = @()
    try {
        foreach ($d in @(Get-CimInstance Win32_PnPEntity -Filter 'ConfigManagerErrorCode <> 0' -ErrorAction Stop)) {
            $code = [int]$d.ConfigManagerErrorCode
            if ($code -eq 22 -or $code -eq 45) { continue }
            if ($Classes.Count -and $Classes -notcontains [string]$d.PNPClass) { continue }
            if (-not $Classes.Count -and $skip -contains [string]$d.PNPClass) { continue }
            $out += [pscustomobject]@{ Id = [string]$d.PNPDeviceID; Name = [string]$d.Name; Class = [string]$d.PNPClass; Code = $code }
        }
    } catch {}
    # Без запятой: вызывать как @(Get-ProblemDevices), иначе пустой список в конвейере выглядит как одно устройство.
    return $out
}

function Restart-PnpDeviceSafe {
    param([string]$InstanceId, [string]$Name)
    try {
        Disable-PnpDevice -InstanceId $InstanceId -Confirm:$false -ErrorAction Stop
        Start-Sleep -Milliseconds 800
        Enable-PnpDevice -InstanceId $InstanceId -Confirm:$false -ErrorAction Stop
        Write-Log ('Перезапущено: ' + $Name)
        return $true
    } catch { Write-Log ('Не удалось перезапустить «' + $Name + '»: ' + $_.Exception.Message) 'warn'; return $false }
}

# --- Центр обновления, вырезанный «оптимизаторами» и сборками ---
# Только то, что блокирует обновления. Политики самого PotatoPC (отложка крупных обновлений,
# без внезапной перезагрузки) не трогаются.

function Get-WuServiceDefaults {
    # Start: 2 авто, 3 вручную. Dll - файл службы в System32 (пусто - своя exe).
    return @(
        @{ Name = 'wuauserv'; Start = 3; Delayed = 0; Group = 'netsvcs'; Dll = 'wuaueng.dll'; Main = 'WUServiceMain'; Display = 'Центр обновления Windows'; Obj = 'LocalSystem'; Must = $true }
        @{ Name = 'BITS'; Start = 3; Delayed = 0; Group = 'netsvcs'; Dll = 'qmgr.dll'; Main = ''; Display = 'Фоновая интеллектуальная служба передачи (BITS)'; Obj = 'LocalSystem'; Must = $true }
        @{ Name = 'UsoSvc'; Start = 2; Delayed = 1; Group = 'netsvcs'; Dll = 'usosvc.dll'; Main = ''; Display = 'Служба оркестратора обновлений'; Obj = 'LocalSystem'; Must = $true }
        @{ Name = 'CryptSvc'; Start = 2; Delayed = 0; Group = 'NetworkService'; Dll = 'cryptsvc.dll'; Main = ''; Display = 'Службы криптографии'; Obj = 'NT Authority\NetworkService'; Must = $false }
        @{ Name = 'TrustedInstaller'; Start = 3; Delayed = 0; Group = ''; Dll = ''; Main = ''; Display = 'Установщик модулей Windows'; Obj = 'LocalSystem'; Must = $false }
        @{ Name = 'WaaSMedicSvc'; Start = 3; Delayed = 0; Group = 'wusvcs'; Dll = 'WaaSMedicSvc.dll'; Main = ''; Display = 'Служба Windows Update Medic'; Obj = 'LocalSystem'; Must = $false }
        @{ Name = 'DoSvc'; Start = 2; Delayed = 1; Group = 'NetworkService'; Dll = 'dosvc.dll'; Main = ''; Display = 'Оптимизация доставки'; Obj = 'NT Authority\NetworkService'; Must = $false }
    )
}

function Get-WuPolicyBlocks {
    # Значения, которые выключают обновления. Value = $null - блокирует любое значение.
    $wu = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
    return @(
        @{ Key = $wu; Name = 'DisableWindowsUpdateAccess'; Value = $null }
        @{ Key = $wu; Name = 'DoNotConnectToWindowsUpdateInternetLocations'; Value = $null }
        @{ Key = $wu; Name = 'SetDisableUXWUAccess'; Value = $null }
        @{ Key = $wu; Name = 'WUServer'; Value = $null }
        @{ Key = $wu; Name = 'WUStatusServer'; Value = $null }
        @{ Key = $wu; Name = 'UpdateServiceUrlAlternate'; Value = $null }
        @{ Key = ($wu + '\AU'); Name = 'NoAutoUpdate'; Value = 1 }
        @{ Key = ($wu + '\AU'); Name = 'UseWUServer'; Value = 1 }
        @{ Key = ($wu + '\AU'); Name = 'AUOptions'; Value = 1 }
        @{ Key = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer'; Name = 'NoWindowsUpdate'; Value = 1 }
        @{ Key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer'; Name = 'NoWindowsUpdate'; Value = 1 }
        @{ Key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\WindowsUpdate'; Name = 'DisableWindowsUpdateAccess'; Value = 1 }
        @{ Key = 'HKLM:\SYSTEM\Internet Communication Management\Internet Communication'; Name = 'DisableWindowsUpdateAccess'; Value = 1 }
    )
}

# Функции, а не переменные: фоновые задачи не видят $script:-переменных.
function Get-WuIfeo { return @('wuauclt.exe', 'UsoClient.exe', 'MoUsoCoreWorker.exe', 'usocoreworker.exe', 'WaaSMedicAgent.exe', 'SIHClient.exe', 'MusNotification.exe', 'MusNotificationUx.exe') }
function Get-WuHostsRx { return '(?i)(windowsupdate|update\.microsoft|wustat|delivery\.mp\.microsoft|dl\.delivery|emdl\.ws\.microsoft|sls\.update|fe[23]\.(update|delivery))' }

function Get-WuBlockers {
    # Что мешает обновлениям. Возвращает список @{ Kind; Text }; пусто - не вырезано.
    $out = New-Object System.Collections.ArrayList
    $add = { param($k, $t) [void]$out.Add(@{ Kind = $k; Text = $t }) }
    $sys = Join-Path $env:WINDIR 'System32'
    foreach ($s in (Get-WuServiceDefaults)) {
        $k = 'HKLM:\SYSTEM\CurrentControlSet\Services\' + $s.Name
        if (-not (Test-Path -LiteralPath $k)) { if ($s.Must) { & $add 'service' ('служба ' + $s.Name + ' удалена') }; continue }
        $st = (Get-ItemProperty -LiteralPath $k -ErrorAction SilentlyContinue).Start
        if ([int]$st -eq 4) { & $add 'service' ('служба ' + $s.Name + ' отключена') }
        if ($s.Dll) {
            $dll = (Get-ItemProperty -LiteralPath ($k + '\Parameters') -ErrorAction SilentlyContinue).ServiceDll
            if ($dll -and ([Environment]::ExpandEnvironmentVariables([string]$dll)) -notlike ('*\' + $s.Dll)) { & $add 'service' ('служба ' + $s.Name + ': подменён файл службы') }
        }
        if ($s.Must -and $s.Dll -and -not (Test-Path -LiteralPath (Join-Path $sys $s.Dll))) { & $add 'files' ('нет файла ' + $s.Dll) }
    }
    foreach ($p in (Get-WuPolicyBlocks)) {
        $v = (Get-ItemProperty -LiteralPath $p.Key -Name $p.Name -ErrorAction SilentlyContinue).($p.Name)
        if ($null -eq $v) { continue }
        if ($null -eq $p.Value -or [string]$v -eq [string]$p.Value) {
            if ($p.Name -eq 'DisableWindowsUpdateAccess' -and [string]$v -eq '0') { continue }
            & $add 'policy' ('политика ' + $p.Name)
        }
    }
    $spv = (Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer' -Name SettingsPageVisibility -ErrorAction SilentlyContinue).SettingsPageVisibility
    if ($spv -and [string]$spv -match '(?i)hide:.*windowsupdate') { & $add 'policy' 'страница «Обновление» скрыта из Параметров' }
    $ux = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings' -ErrorAction SilentlyContinue
    if ($ux -and $ux.PauseUpdatesExpiryTime) {
        try { if ([datetime]::Parse([string]$ux.PauseUpdatesExpiryTime).ToUniversalTime() -gt (Get-Date).ToUniversalTime().AddDays(40)) { & $add 'pause' 'обновления поставлены на паузу на годы вперёд' } } catch {}
    }
    foreach ($e in (Get-WuIfeo)) {
        $d = (Get-ItemProperty -LiteralPath ('HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\' + $e) -Name Debugger -ErrorAction SilentlyContinue).Debugger
        if ($d) { & $add 'ifeo' ('запуск ' + $e + ' заблокирован') }
    }
    $hosts = Join-Path $sys 'drivers\etc\hosts'
    try {
        $hl = @([System.IO.File]::ReadAllLines($hosts) | Where-Object { $_ -notmatch '^\s*#' -and $_ -match (Get-WuHostsRx) })
        if ($hl.Count) { & $add 'hosts' ('в файле hosts заблокированы адреса обновлений (' + $hl.Count + ')') }
    } catch {}
    try {
        $fw = @(Get-NetFirewallRule -Action Block -Enabled True -ErrorAction Stop | Where-Object { $_.DisplayName -match '(?i)update|wuauserv|usosvc|waasmedic|обновлен' })
        if ($fw.Count) { & $add 'firewall' ('правила брандмауэра блокируют обновления (' + $fw.Count + ')') }
    } catch {}
    try {
        $tk = @(Get-ScheduledTask -TaskPath '\Microsoft\Windows\WindowsUpdate\' -ErrorAction SilentlyContinue) + @(Get-ScheduledTask -TaskPath '\Microsoft\Windows\UpdateOrchestrator\' -ErrorAction SilentlyContinue)
        $off = @($tk | Where-Object { $_ -and $_.State -eq 'Disabled' -and $_.TaskName -match '(?i)scan|scheduled start|schedule scan|usoscan' })
        if ($off.Count -ge 2) { & $add 'tasks' ('отключены задачи проверки обновлений (' + $off.Count + ')') }
    } catch {}
    # Без запятой: вызывать как @(Get-WuBlockers).
    return $out.ToArray()
}

function Repair-WindowsUpdateBlocks {
    # Фон. Снимает блокировки и восстанавливает службы. Копия реестра и hosts - для отката из «Истории».
    $sys = Join-Path $env:WINDIR 'System32'
    $found = @(Get-WuBlockers)
    if ($found.Count) { Write-Log ('Найдено: ' + (($found | ForEach-Object { $_.Text }) -join '; ')) } else { Write-Log 'Явных блокировок не найдено - восстанавливаю службы и сбрасываю кэш' }
    if (@($found | Where-Object { $_.Kind -eq 'files' }).Count) {
        Write-Log ('Из Windows удалены файлы обновлений (' + (($found | Where-Object { $_.Kind -eq 'files' } | ForEach-Object { $_.Text }) -join ', ') + '). Без них службы не заработают: нужна переустановка «поверх» с флешки или ISO с сохранением файлов и программ.') 'err'
    }
    [void](New-RestorePoint -Description 'PotatoPC: перед восстановлением Центра обновления')
    $dir = Join-Path $BackupFolder ('wurestore-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    $n = 0
    $keys = @('HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate', 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer', 'HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer',
        'HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\WindowsUpdate', 'HKLM\SYSTEM\Internet Communication Management\Internet Communication', 'HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings')
    $keys += @(Get-WuServiceDefaults | ForEach-Object { 'HKLM\SYSTEM\CurrentControlSet\Services\' + $_.Name })
    $keys += @((Get-WuIfeo) | ForEach-Object { 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\' + $_ })
    foreach ($k in $keys) {
        $ps = $k -replace '^HKLM\\', 'HKLM:\' -replace '^HKCU\\', 'HKCU:\'
        if (-not (Test-Path -LiteralPath $ps)) { continue }
        $n++
        [void](Invoke-ProcessLive -FilePath (Join-Path $sys 'reg.exe') -Arguments ('export "' + $k + '" "' + (Join-Path $dir ($n.ToString('000') + '.reg')) + '" /y') -TimeoutSec 60 -NoCancel -Quiet)
    }
    $hosts = Join-Path $sys 'drivers\etc\hosts'
    if (Test-Path -LiteralPath $hosts) { Copy-Item -LiteralPath $hosts -Destination (Join-Path $dir 'hosts.bak') -Force -ErrorAction SilentlyContinue }
    $ok = $true

    # 1. Политики
    foreach ($p in (Get-WuPolicyBlocks)) {
        $v = (Get-ItemProperty -LiteralPath $p.Key -Name $p.Name -ErrorAction SilentlyContinue).($p.Name)
        if ($null -eq $v) { continue }
        if ($null -ne $p.Value -and [string]$v -ne [string]$p.Value) { continue }
        try { Remove-ItemProperty -LiteralPath $p.Key -Name $p.Name -ErrorAction Stop; Write-Log ('Снята политика ' + $p.Name) 'ok' } catch { Write-Log ('Политика ' + $p.Name + ': ' + $_.Exception.Message) 'warn'; $ok = $false }
    }
    $ek = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer'
    $spv = [string](Get-ItemProperty -LiteralPath $ek -Name SettingsPageVisibility -ErrorAction SilentlyContinue).SettingsPageVisibility
    if ($spv -match '(?i)^hide:') {
        $left = @($spv.Substring(5).Split(';') | Where-Object { $_ -and $_ -notmatch '(?i)windowsupdate|windowsinsider|delivery-optimization' })
        if ($left.Count) { Set-ItemProperty -LiteralPath $ek -Name SettingsPageVisibility -Value ('hide:' + ($left -join ';')) } else { Remove-ItemProperty -LiteralPath $ek -Name SettingsPageVisibility -ErrorAction SilentlyContinue }
        Write-Log 'Страница «Обновление и безопасность» снова видна в Параметрах' 'ok'
    }
    $ux = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'
    # Пауза снимается, только если она на годы вперёд (обычную паузу на неделю-две не трогаем).
    if (@($found | Where-Object { $_.Kind -eq 'pause' }).Count) {
        foreach ($pn in @('PauseUpdatesExpiryTime', 'PauseUpdatesStartTime', 'PauseFeatureUpdatesEndTime', 'PauseFeatureUpdatesStartTime', 'PauseQualityUpdatesEndTime', 'PauseQualityUpdatesStartTime')) {
            $pv = (Get-ItemProperty -LiteralPath $ux -Name $pn -ErrorAction SilentlyContinue).$pn
            if ($pv) { Remove-ItemProperty -LiteralPath $ux -Name $pn -ErrorAction SilentlyContinue }
        }
        Write-Log 'Пауза обновлений снята' 'ok'
    }

    # 2. Блокировка запуска программ обновления (IFEO Debugger)
    foreach ($e in (Get-WuIfeo)) {
        $k = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\' + $e
        if ((Get-ItemProperty -LiteralPath $k -Name Debugger -ErrorAction SilentlyContinue).Debugger) {
            try { Remove-ItemProperty -LiteralPath $k -Name Debugger -ErrorAction Stop; Write-Log ('Разблокирован запуск ' + $e) 'ok' } catch { Write-Log ($e + ': ' + $_.Exception.Message) 'warn'; $ok = $false }
        }
    }

    # 3. hosts
    try {
        $lines = [System.IO.File]::ReadAllLines($hosts)
        $keep = @($lines | Where-Object { $_ -match '^\s*#' -or $_ -notmatch (Get-WuHostsRx) })
        if ($keep.Count -lt $lines.Count) {
            $fi = Get-Item -LiteralPath $hosts -Force
            if ($fi.IsReadOnly) { $fi.IsReadOnly = $false }
            [System.IO.File]::WriteAllLines($hosts, [string[]]$keep, (New-Object System.Text.UTF8Encoding($false)))
            [void](Invoke-ProcessLive -FilePath (Join-Path $sys 'ipconfig.exe') -Arguments '/flushdns' -TimeoutSec 30 -Quiet)
            Write-Log ('Из hosts убраны строки, блокирующие обновления: ' + ($lines.Count - $keep.Count)) 'ok'
        }
    } catch { Write-Log ('hosts: ' + $_.Exception.Message) 'warn'; $ok = $false }

    # 4. Брандмауэр: правила выключаются, а не удаляются - их можно включить обратно.
    try {
        foreach ($r in @(Get-NetFirewallRule -Action Block -Enabled True -ErrorAction Stop | Where-Object { $_.DisplayName -match '(?i)update|wuauserv|usosvc|waasmedic|обновлен' })) {
            Disable-NetFirewallRule -Name $r.Name -ErrorAction SilentlyContinue
            Write-Log ('Выключено правило брандмауэра: ' + $r.DisplayName) 'ok'
        }
    } catch {}

    # 5. Службы: вернуть тип запуска и файл службы, удалённые - создать заново.
    $grpKey = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Svchost'
    foreach ($s in (Get-WuServiceDefaults)) {
        $k = 'HKLM:\SYSTEM\CurrentControlSet\Services\' + $s.Name
        try {
            if (-not (Test-Path -LiteralPath $k)) {
                if (-not $s.Must) { Write-Log ('Службы ' + $s.Name + ' нет - пропускаю') 'warn'; continue }
                if (-not (Test-Path -LiteralPath (Join-Path $sys $s.Dll))) { Write-Log ('Службу ' + $s.Name + ' не создать: нет файла ' + $s.Dll) 'warn'; $ok = $false; continue }
                $bin = '%systemroot%\system32\svchost.exe -k ' + $s.Group + ' -p'
                $r = Invoke-ProcessLive -FilePath (Join-Path $sys 'sc.exe') -Arguments ('create ' + $s.Name + ' binPath= "' + $bin + '" type= share start= demand obj= LocalSystem DisplayName= "' + $s.Display + '"') -TimeoutSec 30 -Quiet
                if ($r.Code -ne 0) { throw ('sc create: код ' + $r.Code) }
                Set-ItemProperty -LiteralPath $k -Name ImagePath -Value $bin -Type ExpandString
                Write-Log ('Служба ' + $s.Name + ' создана заново') 'ok'
                $g = @((Get-ItemProperty -LiteralPath $grpKey -Name $s.Group -ErrorAction SilentlyContinue).($s.Group))
                if ($g -notcontains $s.Name) { Set-ItemProperty -LiteralPath $grpKey -Name $s.Group -Value ([string[]](@($g | Where-Object { $_ }) + $s.Name)) -Type MultiString }
            }
            if ($s.Dll) {
                $pk = $k + '\Parameters'
                if (-not (Test-Path -LiteralPath $pk)) { New-Item -Path $pk -Force | Out-Null }
                $cur = [string](Get-ItemProperty -LiteralPath $pk -Name ServiceDll -ErrorAction SilentlyContinue).ServiceDll
                if (-not $cur -or ([Environment]::ExpandEnvironmentVariables($cur)) -notlike ('*\' + $s.Dll)) {
                    Set-ItemProperty -LiteralPath $pk -Name ServiceDll -Value ('%SystemRoot%\System32\' + $s.Dll) -Type ExpandString
                    Write-Log ('Служба ' + $s.Name + ': возвращён файл ' + $s.Dll) 'ok'
                }
                if ($s.Main -and -not (Get-ItemProperty -LiteralPath $pk -Name ServiceMain -ErrorAction SilentlyContinue).ServiceMain) { Set-ItemProperty -LiteralPath $pk -Name ServiceMain -Value $s.Main -Type String }
            }
            $st = [int](Get-ItemProperty -LiteralPath $k -ErrorAction SilentlyContinue).Start
            if ($st -eq 4 -or ($s.Must -and $st -ne $s.Start)) {
                Set-ItemProperty -LiteralPath $k -Name Start -Value $s.Start -Type DWord -ErrorAction Stop
                if ($s.Delayed) { Set-ItemProperty -LiteralPath $k -Name DelayedAutostart -Value 1 -Type DWord -ErrorAction SilentlyContinue }
                Write-Log ('Служба ' + $s.Name + ': тип запуска ' + $(if ($s.Start -eq 2) { 'автоматически' } else { 'вручную' })) 'ok'
            }
        } catch { Write-Log ('Служба ' + $s.Name + ': ' + $_.Exception.Message) 'warn'; if ($s.Must) { $ok = $false } }
    }

    # 6. Задачи планировщика
    foreach ($tp in @('\Microsoft\Windows\WindowsUpdate\', '\Microsoft\Windows\UpdateOrchestrator\', '\Microsoft\Windows\WaaSMedic\')) {
        foreach ($t in @(Get-ScheduledTask -TaskPath $tp -ErrorAction SilentlyContinue | Where-Object { $_.State -eq 'Disabled' })) {
            try { Enable-ScheduledTask -TaskPath $t.TaskPath -TaskName $t.TaskName -ErrorAction Stop | Out-Null; Write-Log ('Включена задача ' + $t.TaskName) } catch {}
        }
    }

    Add-History -Kind 'registry' -Name 'Восстановление Центра обновления: копия до изменений' -Detail (($found | ForEach-Object { $_.Text }) -join '; ') -Ref $dir

    # 7. Кэш обновлений и запуск служб
    [void](Invoke-RepairTool -Id 'wu')
    foreach ($n2 in @('CryptSvc', 'BITS', 'wuauserv', 'UsoSvc')) {
        try { Start-Service -Name $n2 -ErrorAction Stop } catch { Write-Log ('Служба ' + $n2 + ' не запускается: ' + $_.Exception.Message) 'warn'; if ($n2 -eq 'wuauserv') { $ok = $false } }
    }
    $uso = Join-Path $sys 'UsoClient.exe'
    if (Test-Path -LiteralPath $uso) { try { Start-Process -FilePath $uso -ArgumentList 'StartScan' -WindowStyle Hidden; Write-Log 'Запущен поиск обновлений' } catch {} }
    $left = @(Get-WuBlockers | Where-Object { $_.Kind -ne 'tasks' })
    if ($left.Count) { Write-Log ('Осталось: ' + (($left | ForEach-Object { $_.Text }) -join '; ')) 'warn'; $ok = $false }
    if ($ok) { Write-Log 'Центр обновления восстановлен. Перезагрузите компьютер и откройте Параметры → Обновление.' 'ok' }
    return $ok
}

function Invoke-RepairTool {
    param([string]$Id)
    $sys = Join-Path $env:WINDIR 'System32'
    $ok = $true
    switch ($Id) {
        'sfcdism' {
            Write-Log 'DISM /RestoreHealth (может долго стоять на 20% и 62% - это нормально)...'
            $r = Invoke-ProcessLive -FilePath (Join-Path $sys 'dism.exe') -Arguments '/Online /Cleanup-Image /RestoreHealth' -TimeoutSec 5400 -Encoding oem
            if ($r.Code -ne 0) { Write-Log ('DISM завершился с кодом ' + $r.Code) 'warn'; $ok = $false }
            if (Test-JobCancel) { return $false }
            Write-Log 'SFC /scannow...'
            $r = Invoke-ProcessLive -FilePath (Join-Path $sys 'sfc.exe') -Arguments '/scannow' -TimeoutSec 5400 -Encoding unicode
            if ($r.Output -match '(?i)did not find any integrity|не обнаружила нарушений') { Write-Log 'Системные файлы в порядке' 'ok' }
            elseif ($r.Output -match '(?i)successfully repaired|успешно их восстановила') { Write-Log 'Повреждённые файлы восстановлены. Перезагрузите компьютер.' 'ok' }
            elseif ($r.Output -match '(?i)unable to fix|не может восстановить') { Write-Log 'SFC нашла файлы, которые не смогла восстановить. Подробности: C:\Windows\Logs\CBS\CBS.log' 'warn'; $ok = $false }
        }
        'chkdsk' {
            $r = Invoke-ProcessLive -FilePath (Join-Path $sys 'chkdsk.exe') -Arguments ($env:SystemDrive + ' /scan') -TimeoutSec 3600 -Encoding oem
            $ok = ($r.Code -eq 0)
            if ($r.Code -eq 0) { Write-Log 'Ошибок файловой системы не найдено' 'ok' } else { Write-Log 'Найдены ошибки. Нажмите «Исправить диск при перезагрузке».' 'warn' }
        }
        'chkdskboot' {
            $r = Invoke-ProcessLive -FilePath (Join-Path $sys 'fsutil.exe') -Arguments ('dirty set ' + $env:SystemDrive) -TimeoutSec 60 -NoCancel -Encoding oem
            $ok = ($r.Code -eq 0)
            if ($ok) { Write-Log 'Проверка с исправлением запланирована на следующую загрузку' 'ok' }
        }
        'net' {
            foreach ($a in @('winsock reset', 'int ip reset', 'int ipv6 reset')) { [void](Invoke-ProcessLive -FilePath (Join-Path $sys 'netsh.exe') -Arguments $a -TimeoutSec 120 -NoCancel -Encoding oem) }
            [void](Invoke-ProcessLive -FilePath (Join-Path $sys 'ipconfig.exe') -Arguments '/flushdns' -TimeoutSec 60 -Encoding oem)
            Write-Log 'Сеть сброшена. Перезагрузите компьютер.' 'ok'
        }
        'wu' {
            $svcs = @('wuauserv', 'bits', 'cryptsvc', 'msiserver')
            foreach ($s in $svcs) { Stop-Service -Name $s -Force -ErrorAction SilentlyContinue }
            $stamp = Get-Date -Format 'yyyyMMddHHmmss'
            foreach ($d in @((Join-Path $env:WINDIR 'SoftwareDistribution'), (Join-Path $sys 'catroot2'))) {
                if (Test-Path -LiteralPath $d) {
                    try { Rename-Item -LiteralPath $d -NewName ((Split-Path $d -Leaf) + '.old-' + $stamp) -ErrorAction Stop; Write-Log ('Переименовано: ' + $d) }
                    catch { Write-Log ('Не удалось переименовать ' + $d + ': ' + $_.Exception.Message) 'warn'; $ok = $false }
                }
            }
            foreach ($s in $svcs) { Start-Service -Name $s -ErrorAction SilentlyContinue }
            if ($ok) { Write-Log 'Центр обновления сброшен. Старые папки с суффиксом .old можно удалить позже.' 'ok' }
            else { Write-Log 'Кэш обновлений сброшен не полностью: перезагрузите компьютер и повторите' 'warn' }
        }
        'icons' {
            Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
            Start-Sleep -Seconds 2
            foreach ($f in @((Join-Path $env:LOCALAPPDATA 'IconCache.db')) + @(Get-ChildItem -Path (Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Explorer') -Filter 'iconcache*' -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })) {
                try { Remove-Item -LiteralPath $f -Force -ErrorAction Stop } catch {}
            }
            Start-Process explorer.exe
            Write-Log 'Кэш значков пересоздан' 'ok'
        }
        'store' { Start-Process (Join-Path $sys 'wsreset.exe'); Write-Log 'Кэш Магазина сбрасывается - откроется окно Microsoft Store' 'ok' }
        'time' {
            $w32 = Join-Path $sys 'w32tm.exe'
            try {
                $svc = Get-Service -Name w32time -ErrorAction Stop
                if ($svc.StartType -eq 'Disabled') { Set-Service -Name w32time -StartupType Manual; Write-Log 'Служба времени была отключена - включена (вручную)' 'warn' }
                Restart-Service -Name w32time -Force -ErrorAction SilentlyContinue
                if ((Get-Service -Name w32time).Status -ne 'Running') { Start-Service -Name w32time -ErrorAction Stop }
                [void](Invoke-ProcessLive -FilePath $w32 -Arguments '/config /update' -TimeoutSec 60 -Encoding oem)
                $r = Invoke-ProcessLive -FilePath $w32 -Arguments '/resync /force' -TimeoutSec 120 -Encoding oem
                if ($r.Code -ne 0) {
                    Write-Log 'Первая попытка не удалась - сверяю с time.windows.com' 'warn'
                    [void](Invoke-ProcessLive -FilePath $w32 -Arguments '/config /manualpeerlist:time.windows.com,0x9 /syncfromflags:manual /update' -TimeoutSec 60 -Encoding oem)
                    $r = Invoke-ProcessLive -FilePath $w32 -Arguments '/resync /force' -TimeoutSec 120 -Encoding oem
                }
                if ($r.Code -eq 0) { Write-Log ('Часы сверены. Сейчас: ' + (Get-Date -Format 'dd.MM.yyyy HH:mm:ss')) 'ok' }
                else { Write-Log 'Не удалось сверить часы - проверьте интернет' 'warn'; $ok = $false }
            } catch { Write-Log ('Служба времени: ' + $_.Exception.Message) 'warn'; $ok = $false }
        }
        'print' {
            try {
                Stop-Service -Name Spooler -Force -ErrorAction Stop
                $n = 0
                foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path $sys 'spool\PRINTERS') -File -Force -ErrorAction SilentlyContinue)) { try { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop; $n++ } catch {} }
                Start-Service -Name Spooler -ErrorAction Stop
                Write-Log ('Очередь печати очищена (заданий удалено: ' + $n + '), диспетчер печати перезапущен') 'ok'
            } catch { Write-Log ('Диспетчер печати: ' + $_.Exception.Message) 'warn'; $ok = $false }
        }
        'wurestore' { $ok = Repair-WindowsUpdateBlocks }
        'sound' {
            # 1. Службы: сначала AudioEndpointBuilder, от неё зависит Windows Audio.
            foreach ($n in @('AudioEndpointBuilder', 'Audiosrv')) {
                try {
                    $svc = Get-Service -Name $n -ErrorAction Stop
                    if ($svc.StartType -eq 'Disabled' -or $svc.StartType -eq 'Manual') { Set-Service -Name $n -StartupType Automatic -ErrorAction Stop; Write-Log ('Служба ' + $svc.DisplayName + ': тип запуска - автоматически') }
                    if ($svc.Status -ne 'Running') { Start-Service -Name $n -ErrorAction Stop; Write-Log ('Служба ' + $svc.DisplayName + ' запущена') 'ok' }
                } catch { Write-Log ('Служба ' + $n + ': ' + $_.Exception.Message) 'warn'; $ok = $false }
            }
            # 2. Устройства с ошибкой перезапускаем. Отключённые включаем, только если звука нет совсем:
            #    HDMI-звук монитора часто отключают нарочно.
            Start-Sleep -Seconds 1
            $noOut = $true
            if (Initialize-PotatoAudio) { try { $noOut = -not [PotatoAudio]::HasDefault() } catch {} }
            foreach ($d in @(Get-CimInstance Win32_PnPEntity -Filter "PNPClass = 'MEDIA' OR PNPClass = 'AudioEndpoint'" -ErrorAction SilentlyContinue | Where-Object { [int]$_.ConfigManagerErrorCode -ne 0 })) {
                $code = [int]$d.ConfigManagerErrorCode
                if ($code -eq 45) { continue }
                if ($code -eq 22) {
                    if (-not $noOut) { continue }
                    try { Enable-PnpDevice -InstanceId $d.PNPDeviceID -Confirm:$false -ErrorAction Stop; Write-Log ('Включено устройство: ' + $d.Name) 'ok' }
                    catch { Write-Log ('Не удалось включить «' + $d.Name + '»: ' + $_.Exception.Message) 'warn'; $ok = $false }
                } elseif ($code -eq 28) {
                    Write-Log ('Нет драйвера: ' + $d.Name + ' - установите его на вкладке «Драйверы»') 'warn'; $ok = $false
                } else {
                    if (-not (Restart-PnpDeviceSafe -InstanceId $d.PNPDeviceID -Name $d.Name)) { $ok = $false }
                }
            }
            # 3. Громкость и «без звука» у устройства по умолчанию.
            Start-Sleep -Seconds 1
            if (Initialize-PotatoAudio) {
                try {
                    if (-not [PotatoAudio]::HasDefault()) { Write-Log 'Windows не видит ни одного устройства вывода звука: проверьте, что колонки или наушники подключены, и драйвер на вкладке «Драйверы»' 'warn'; $ok = $false }
                    else {
                        if ([PotatoAudio]::GetMute()) { [PotatoAudio]::SetMute($false); Write-Log 'Снят режим «без звука»' 'ok' }
                        $v = [PotatoAudio]::GetVolume()
                        if ($v -ge 0 -and $v -lt 10) { [PotatoAudio]::SetVolume(50); Write-Log ('Громкость была ' + $v + '% - поставлена 50%') 'ok' }
                    }
                } catch { Write-Log ('Громкость: ' + $_.Exception.Message) 'warn' }
            }
            if ($ok) { Write-Log 'Звук проверен и починен' 'ok' }
        }
        'devices' {
            $list = @(Get-ProblemDevices)
            if (-not $list.Count) { Write-Log 'Устройств с ошибками нет' 'ok' }
            foreach ($d in $list) {
                if ($d.Code -eq 28) { Write-Log ('Нет драйвера: ' + $d.Name + ' - установите его на вкладке «Драйверы»') 'warn'; $ok = $false; continue }
                if (-not (Restart-PnpDeviceSafe -InstanceId $d.Id -Name $d.Name)) { $ok = $false }
            }
            $left = @(Get-ProblemDevices)
            if ($list.Count -and -not $left.Count) { Write-Log 'Все устройства работают' 'ok' }
            elseif ($left.Count) { Write-Log ('Остались с ошибкой: ' + (($left | ForEach-Object { $_.Name }) -join ', ')) 'warn'; $ok = $false }
        }
        'winget' { $ok = Repair-WingetClient }
    }
    $tt = @(Get-RepairTools | Where-Object { $_.Id -eq $Id })[0]
    Add-History -Kind 'service' -Name ('Обслуживание: ' + $(if ($tt) { $tt.Title } else { $Id })) -Result $(if ($ok) { 'ok' } else { 'fail' })
    return $ok
}

# --- Авто-диагностика «Починить Windows» ---
# Каждая проверка только смотрит и ничего не меняет. Результат: Level ok | bad | warn | skip,
# Fix - Id починки из Get-RepairTools (пусто - автоматически не починить), Page - куда отправить руками.

function Test-PingHost {
    param([string]$HostName, [int]$TimeoutMs = 1500)
    try {
        $r = (New-Object System.Net.NetworkInformation.Ping).Send($HostName, $TimeoutMs)
        if ($r.Status -eq 'Success') { return [int]$r.RoundtripTime }
    } catch {}
    return -1
}

function Get-RepairDiagnosis {
    param([string[]]$Only = @())
    $all = @('net', 'sound', 'time', 'wu', 'print', 'disk', 'devices', 'files')
    $areas = if ($Only.Count) { @($all | Where-Object { $Only -contains $_ }) } else { $all }
    $res = New-Object System.Collections.ArrayList
    $mk = { param($Area, $Title, $How, $Level, $Text, $Fix = '', $Page = '') [void]$res.Add(@{ Area = $Area; Title = $Title; How = $How; Level = $Level; Text = $Text; Fix = $Fix; Page = $Page }) }
    # Перепроверка только части пунктов идёт без шага «Интернет» - тогда считаем, что он есть.
    $netOk = $areas -notcontains 'net'
    $i = 0
    foreach ($a in $areas) {
        if (Test-JobCancel) { break }
        Set-JobProgress -Value ($i / $areas.Count) -Status ('Проверка ' + ($i + 1) + ' из ' + $areas.Count)
        $i++
        try {
            switch ($a) {
                'net' {
                    $how = 'адаптер → роутер → интернет → адреса сайтов (DNS)'
                    $up = @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' })
                    if (-not $up.Count) { & $mk 'net' 'Интернет' $how 'bad' 'Нет подключения: кабель не вставлен или Wi-Fi не подключён' '' 'network'; break }
                    $gw = @(Get-NetIPConfiguration -ErrorAction SilentlyContinue | Where-Object { $_.IPv4DefaultGateway } | ForEach-Object { $_.IPv4DefaultGateway.NextHop }) | Select-Object -First 1
                    $pGw = if ($gw) { Test-PingHost $gw } else { -1 }
                    $pNet = Test-PingHost '1.1.1.1'
                    if ($pNet -lt 0) { $pNet = Test-PingHost '8.8.8.8' }
                    $dns = $false
                    try { $dns = [bool](@([System.Net.Dns]::GetHostAddresses('www.msftconnecttest.com')).Count) } catch {}
                    if ($pNet -ge 0 -and $dns) { $netOk = $true; & $mk 'net' 'Интернет' $how 'ok' ('Работает, отклик ' + $pNet + ' мс') }
                    elseif ($pNet -ge 0) { & $mk 'net' 'Интернет' $how 'bad' 'Интернет есть, но адреса сайтов не открываются (DNS)' 'net' }
                    elseif (-not $gw) { & $mk 'net' 'Интернет' $how 'bad' 'Адаптер подключён, но адрес от роутера не получен' 'net' 'network' }
                    elseif ($pGw -lt 0) { & $mk 'net' 'Интернет' $how 'warn' 'Роутер не отвечает: перезагрузите роутер и проверьте кабель' '' 'network' }
                    else { & $mk 'net' 'Интернет' $how 'bad' 'До роутера доходит, дальше нет: проблема у провайдера или в настройках сети' 'net' 'network' }
                }
                'sound' {
                    $how = 'службы звука, устройство вывода, драйвер, громкость'
                    $bad = @()
                    foreach ($n in @('AudioEndpointBuilder', 'Audiosrv')) {
                        $svc = Get-Service -Name $n -ErrorAction SilentlyContinue
                        if ($svc -and ($svc.Status -ne 'Running' -or $svc.StartType -eq 'Disabled')) { $bad += ('служба «' + $svc.DisplayName + '» ' + $(if ($svc.StartType -eq 'Disabled') { 'отключена' } else { 'остановлена' })) }
                    }
                    $media = @(Get-CimInstance Win32_PnPEntity -Filter "PNPClass = 'MEDIA' OR PNPClass = 'AudioEndpoint'" -ErrorAction SilentlyContinue)
                    $noDrv = @($media | Where-Object { [int]$_.ConfigManagerErrorCode -eq 28 })
                    $off = @($media | Where-Object { [int]$_.ConfigManagerErrorCode -eq 22 })
                    foreach ($d in @($media | Where-Object { $c = [int]$_.ConfigManagerErrorCode; $c -ne 0 -and $c -ne 22 -and $c -ne 28 -and $c -ne 45 })) { $bad += ('«' + $d.Name + '»: ошибка драйвера (код ' + $d.ConfigManagerErrorCode + ')') }
                    $hasDev = $null
                    if (-not $bad.Count -and (Initialize-PotatoAudio)) {
                        try {
                            $hasDev = [PotatoAudio]::HasDefault()
                            if ($hasDev) {
                                if ([PotatoAudio]::GetMute()) { $bad += 'включён режим «без звука»' }
                                $v = [PotatoAudio]::GetVolume(); if ($v -ge 0 -and $v -lt 10) { $bad += ('громкость ' + $v + '%') }
                            }
                        } catch {}
                    }
                    # Отключённое устройство - поломка, только если звука нет вообще (HDMI монитора часто отключают нарочно).
                    if (-not $bad.Count -and $hasDev -eq $false -and $off.Count) { $bad += ('«' + $off[0].Name + '» отключено') }
                    if ($bad.Count) { & $mk 'sound' 'Звук' $how 'bad' (($bad -join ', ').Substring(0, 1).ToUpper() + ($bad -join ', ').Substring(1)) 'sound' }
                    elseif ($noDrv.Count) { & $mk 'sound' 'Звук' $how 'bad' ('Нет драйвера звука: ' + $noDrv[0].Name) '' 'drivers' }
                    elseif ($hasDev -eq $false) { & $mk 'sound' 'Звук' $how 'warn' 'Windows не видит колонок или наушников - проверьте, что они подключены' '' 'drivers' }
                    else { & $mk 'sound' 'Звук' $how 'ok' 'В порядке' }
                }
                'time' {
                    $how = 'сверка часов с сервером в интернете'
                    $svc = Get-Service -Name w32time -ErrorAction SilentlyContinue
                    if (-not $netOk) { & $mk 'time' 'Время' $how 'skip' 'Нет интернета - не с чем сверить'; break }
                    $srv = $null
                    try {
                        $rq = [System.Net.WebRequest]::Create('http://www.msftconnecttest.com/connecttest.txt')
                        $rq.Method = 'HEAD'; $rq.Timeout = 5000
                        $rp = $rq.GetResponse(); $hd = $rp.Headers['Date']; $rp.Close()
                        if ($hd) { $srv = [datetime]::Parse($hd, [System.Globalization.CultureInfo]::InvariantCulture).ToUniversalTime() }
                    } catch {}
                    if (-not $srv) { & $mk 'time' 'Время' $how 'skip' 'Сервер времени не ответил'; break }
                    $diff = [math]::Abs(((Get-Date).ToUniversalTime() - $srv).TotalSeconds)
                    if ($diff -gt 120) { & $mk 'time' 'Время' $how 'bad' ('Часы сбиты на ' + $(if ($diff -ge 3600) { Format-Duration $diff } else { [string][int]($diff / 60) + ' мин' })) 'time' }
                    elseif ($svc -and $svc.StartType -eq 'Disabled') { & $mk 'time' 'Время' $how 'warn' 'Часы верные, но служба времени отключена - со временем уплывут' 'time' }
                    else { & $mk 'time' 'Время' $how 'ok' ('Расхождение ' + [int]$diff + ' сек - норма') }
                }
                'wu' {
                    $how = 'службы, политики, hosts, брандмауэр, ошибки установки'
                    $svc = Get-Service -Name wuauserv -ErrorAction SilentlyContinue
                    $blk = @(Get-WuBlockers)
                    $cut = @($blk | Where-Object { $_.Kind -eq 'files' })
                    $fails = @()
                    try { $fails = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-WindowsUpdateClient'; Id = 20; StartTime = (Get-Date).AddDays(-14) } -MaxEvents 50 -ErrorAction Stop) } catch {}
                    if ($cut.Count) { & $mk 'wu' 'Центр обновления' $how 'bad' ('Вырезан вместе с файлами (' + (($cut | ForEach-Object { $_.Text }) -join ', ') + '): нужна переустановка «поверх» с флешки с сохранением файлов') }
                    elseif ($blk.Count) { & $mk 'wu' 'Центр обновления' $how 'bad' ('Обновления вырезаны: ' + (($blk | Select-Object -First 3 | ForEach-Object { $_.Text }) -join ', ') + $(if ($blk.Count -gt 3) { ' и ещё ' + ($blk.Count - 3) } else { '' })) 'wurestore' }
                    elseif ($fails.Count -ge 3) { & $mk 'wu' 'Центр обновления' $how 'bad' ('Обновления не ставятся: ' + $fails.Count + ' ошибок за 2 недели') 'wu' }
                    else { & $mk 'wu' 'Центр обновления' $how 'ok' 'В порядке' }
                }
                'print' {
                    $how = 'диспетчер печати, зависшие задания'
                    $pr = @()
                    try { $pr = @(Get-CimInstance Win32_Printer -ErrorAction Stop | Where-Object { $_.PortName -notmatch '^(PORTPROMPT|nul|SHRFAX|XPS|FILE|OneNote)' -and $_.Name -notmatch '(?i)pdf|xps|onenote|fax|факс' }) } catch {}
                    if (-not $pr.Count) { & $mk 'print' 'Печать' $how 'skip' 'Принтеров нет'; break }
                    $sp = Get-Service -Name Spooler -ErrorAction SilentlyContinue
                    $old = @(Get-ChildItem -LiteralPath (Join-Path $env:WINDIR 'System32\spool\PRINTERS') -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -lt (Get-Date).AddMinutes(-15) })
                    if ($sp -and $sp.Status -ne 'Running') { & $mk 'print' 'Печать' $how 'bad' 'Диспетчер печати остановлен' 'print' }
                    elseif ($old.Count) { & $mk 'print' 'Печать' $how 'bad' 'В очереди застряли задания' 'print' }
                    else { & $mk 'print' 'Печать' $how 'ok' ('Принтеров: ' + $pr.Count + ', очередь пустая') }
                }
                'disk' {
                    $how = 'здоровье диска, ошибки файловой системы, свободное место'
                    $sick = @()
                    try { $sick = @(Get-PhysicalDisk -ErrorAction Stop | Where-Object { $_.HealthStatus -and [string]$_.HealthStatus -ne 'Healthy' }) } catch {}
                    $ntfs = @()
                    try { $ntfs = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Ntfs'; Id = 55, 98; StartTime = (Get-Date).AddDays(-30) } -MaxEvents 5 -ErrorAction Stop) } catch {}
                    $d = Get-SystemDriveInfo
                    $freePct = if ($d.Total -gt 0) { $d.Free / $d.Total } else { 1 }
                    if ($sick.Count) { & $mk 'disk' ('Диск ' + $env:SystemDrive) $how 'bad' ('Диск «' + $sick[0].FriendlyName + '» сообщает о неисправности - скопируйте важные файлы') }
                    elseif ($ntfs.Count) { & $mk 'disk' ('Диск ' + $env:SystemDrive) $how 'bad' 'Windows находила ошибки файловой системы' 'chkdsk' }
                    elseif ($freePct -lt 0.10) { & $mk 'disk' ('Диск ' + $env:SystemDrive) $how 'warn' ('Мало места: свободно ' + (Format-Size $d.Free)) '' 'clean' }
                    else { & $mk 'disk' ('Диск ' + $env:SystemDrive) $how 'ok' ('Здоров, свободно ' + (Format-Size $d.Free)) }
                }
                'devices' {
                    $how = 'Диспетчер устройств: жёлтые знаки и ошибки драйверов'
                    $list = @(Get-ProblemDevices | Where-Object { $_.Class -ne 'MEDIA' -and $_.Class -ne 'AudioEndpoint' })
                    $noDrv = @($list | Where-Object { $_.Code -eq 28 })
                    $err = @($list | Where-Object { $_.Code -ne 28 })
                    if ($err.Count) { & $mk 'devices' 'Устройства' $how 'bad' ('С ошибкой: ' + (($err | Select-Object -First 3 | ForEach-Object { $_.Name }) -join ', ') + $(if ($err.Count -gt 3) { ' и ещё ' + ($err.Count - 3) } else { '' })) 'devices' }
                    elseif ($noDrv.Count) { & $mk 'devices' 'Устройства' $how 'warn' ('Без драйвера: ' + (($noDrv | Select-Object -First 3 | ForEach-Object { $_.Name }) -join ', ')) '' 'drivers' }
                    else { & $mk 'devices' 'Устройства' $how 'ok' 'Ошибок нет' }
                }
                'files' {
                    $how = 'быстрая проверка хранилища компонентов (DISM /CheckHealth)'
                    $r = Invoke-ProcessLive -FilePath (Join-Path $env:WINDIR 'System32\dism.exe') -Arguments '/Online /Cleanup-Image /CheckHealth' -TimeoutSec 300 -Encoding oem -Quiet
                    if ($r.Output -match '(?i)not repairable|не подлежит восстановлению') { & $mk 'files' 'Системные файлы' $how 'bad' 'Повреждения, которые DISM не восстановит: нужна переустановка поверх' }
                    elseif ($r.Output -match '(?i)is repairable|подлежит восстановлению') { & $mk 'files' 'Системные файлы' $how 'bad' 'Найдены повреждения - можно починить (15-40 минут)' 'sfcdism' }
                    elseif ($r.Code -eq 0) { & $mk 'files' 'Системные файлы' $how 'ok' 'Повреждений нет' }
                    else { & $mk 'files' 'Системные файлы' $how 'skip' ('Не удалось проверить (код ' + $r.Code + ')') }
                }
            }
        } catch { & $mk $a $a '' 'skip' ('Не удалось проверить: ' + $_.Exception.Message) }
    }
    return , @($res)
}

# --- Автообслуживание по расписанию ---

function Get-MaintenanceScript {
    return @'
# PotatoPC: еженедельное обслуживание (запускается планировщиком от SYSTEM).
$ErrorActionPreference = 'Continue'
$base = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = Join-Path $env:ProgramData 'PotatoPC'
$log = Join-Path $root 'logs\maintenance.log'
New-Item -ItemType Directory -Path (Split-Path $log) -Force -ErrorAction SilentlyContinue | Out-Null
function L($m) { Add-Content -LiteralPath $log -Value ((Get-Date -Format 's') + ' ' + $m) -Encoding UTF8 }
L 'Старт обслуживания'
$cfg = Get-Content -LiteralPath (Join-Path $base 'maintenance.json') -Raw -Encoding UTF8 | ConvertFrom-Json
. (Join-Path $base 'CleanGuard.ps1')
$paths = @()
if ($cfg.Temp) {
    $paths += (Join-Path $env:WINDIR 'Temp')
    $paths += (Join-Path $env:ProgramData 'Microsoft\Windows\WER\ReportArchive')
}
foreach ($p in @(Get-CimInstance Win32_UserProfile | Where-Object { -not $_.Special -and $_.LocalPath -and (Test-Path -LiteralPath $_.LocalPath) })) {
    $lp = $p.LocalPath
    if ($cfg.Temp) { $paths += @((Join-Path $lp 'AppData\Local\Temp'), (Join-Path $lp 'AppData\Local\Microsoft\Windows\WER'), (Join-Path $lp 'AppData\Local\CrashDumps')) }
    if ($cfg.Browsers) {
        foreach ($b in @('Google\Chrome\User Data\Default\Cache\Cache_Data', 'Microsoft\Edge\User Data\Default\Cache\Cache_Data', 'BraveSoftware\Brave-Browser\User Data\Default\Cache\Cache_Data', 'Yandex\YandexBrowser\User Data\Default\Cache\Cache_Data')) {
            $paths += (Join-Path $lp ('AppData\Local\' + $b))
        }
    }
}
$paths = @($paths | Where-Object { Test-Path -LiteralPath $_ })
if ($paths.Count) {
    Reset-CleanRemovedReport
    [void](Clear-CleanPaths -Resolved $paths -MinAgeDays 2)
    $rep = Get-CleanRemovedReport
    L ('Очистка: удалено ' + $rep.Count + ' файлов, ' + [math]::Round($rep.Bytes / 1MB) + ' МБ')
}
if ($cfg.Defender) { try { Update-MpSignature -ErrorAction Stop; L 'Базы Защитника обновлены' } catch { L ('Базы Защитника: ' + $_.Exception.Message) } }
if ($cfg.RestorePoint) {
    try {
        Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore' -Name SystemRestorePointCreationFrequency -Value 0 -Type DWord -ErrorAction SilentlyContinue
        Checkpoint-Computer -Description 'PotatoPC: еженедельная точка' -RestorePointType MODIFY_SETTINGS -ErrorAction Stop; L 'Точка восстановления создана'
    } catch { L ('Точка восстановления: ' + $_.Exception.Message) }
}
try {
    $h = @{ Time = (Get-Date).ToString('s'); Kind = 'maintenance'; Name = 'Автообслуживание по расписанию'; Result = 'ok'; Detail = ''; Ref = ''; Pc = $env:COMPUTERNAME } | ConvertTo-Json -Compress
    Add-Content -LiteralPath (Join-Path $root 'history.jsonl') -Value $h -Encoding UTF8
} catch {}
L 'Готово'
'@
}

function Get-MaintenanceState {
    $r = @{ On = $false; Config = $null; Last = $null; Result = $null; Next = $null }
    try {
        $t = Get-ScheduledTask -TaskName 'PotatoPC Maintenance' -TaskPath '\PotatoPC\' -ErrorAction Stop
        $r.On = ($t.State -ne 'Disabled')
        $i = Get-ScheduledTaskInfo -TaskName 'PotatoPC Maintenance' -TaskPath '\PotatoPC\' -ErrorAction SilentlyContinue
        if ($i) { $r.Last = $i.LastRunTime; $r.Result = $i.LastTaskResult; $r.Next = $i.NextRunTime }
    } catch {}
    try { $r.Config = Get-Content -LiteralPath (Join-Path $env:ProgramData 'PotatoPC\maintenance\maintenance.json') -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop } catch {}
    return $r
}

function Register-Maintenance {
    param($Config)
    $dir = Join-Path $env:ProgramData 'PotatoPC\maintenance'
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    # Задача выполняется от SYSTEM, поэтому писать в папку могут только администраторы,
    # иначе обычный пользователь подменил бы скрипт и получил права системы.
    & icacls.exe $dir /inheritance:r /grant:r '*S-1-5-32-544:(OI)(CI)F' '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-545:(OI)(CI)RX' | Out-Null
    Copy-Item -LiteralPath $CleanGuardPath -Destination (Join-Path $dir 'CleanGuard.ps1') -Force
    $utf8 = New-Object System.Text.UTF8Encoding($true)
    [System.IO.File]::WriteAllText((Join-Path $dir 'maintenance.ps1'), (Get-MaintenanceScript), $utf8)
    [System.IO.File]::WriteAllText((Join-Path $dir 'maintenance.json'), ($Config | ConvertTo-Json), $utf8)
    $days = @($Config.Days | ForEach-Object { [System.DayOfWeek]$_ })
    $at = [datetime]::ParseExact($Config.Time, 'HH:mm', $null)
    $trigger = New-ScheduledTaskTrigger -Weekly -DaysOfWeek $days -At $at
    $action = New-ScheduledTaskAction -Execute (Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe') -Argument ('-NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + (Join-Path $dir 'maintenance.ps1') + '"')
    $principal = New-ScheduledTaskPrincipal -UserId 'S-1-5-18' -RunLevel Highest
    $settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Hours 2) -DontStopIfGoingOnBatteries -AllowStartIfOnBatteries
    Register-ScheduledTask -TaskName 'PotatoPC Maintenance' -TaskPath '\PotatoPC\' -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Description 'PotatoPC: еженедельная чистка и обслуживание' -Force | Out-Null
    Add-History -Kind 'service' -Name 'Автообслуживание включено'
}

function Unregister-Maintenance {
    try { Unregister-ScheduledTask -TaskName 'PotatoPC Maintenance' -TaskPath '\PotatoPC\' -Confirm:$false -ErrorAction Stop } catch {}
    Add-History -Kind 'service' -Name 'Автообслуживание выключено'
}

function Build-Page_service {
    $ui = @{ Days = @{}; DayBtns = @() }
    $L = New-PageLayout -Title 'Обслуживание' -Subtitle 'Починка Windows, обслуживание по расписанию и данные PotatoPC'
    $all = New-Button -Text 'Починить Windows' -Icon 'shield' -Kind Primary -OnClick { Start-AutoRepair }
    $refresh = New-Button -Text 'Обновить' -Icon 'refresh' -Kind Ghost -OnClick { Show-Page_service }
    $refresh.Margin = New-Thickness 10, 0, 0, 0
    $all.Margin = New-Thickness 10, 0, 0, 0
    [void]$L.HeaderRight.Children.Add($refresh)
    [void]$L.HeaderRight.Children.Add($all)
    # Авто-диагностика: сначала только смотрит, потом чинит найденное.
    $ui.DiagBtn = New-Button -Text 'Проверить и починить' -Icon 'search' -Kind Small -OnClick { Start-AutoRepair }
    $as = New-Section -Title 'Починить Windows автоматически' -Right @($ui.DiagBtn)
    $intro = 'Что-то не работает, а что именно - непонятно? PotatoPC проверит интернет, звук, время, Центр обновления, печать, диск, устройства и системные файлы, покажет, что сломано, и починит только это. Пока идёт проверка, ничего не меняется.'
    [void]$as.Body.Children.Add((New-Text -Text $intro -Size 13 -Color 'Muted' -Wrap -Margin (16, 0, 16, 12)))
    $ui.DiagBanner = New-Stack -Margin (16, 0, 16, 0)
    $ui.DiagList = New-Stack
    [void]$as.Body.Children.Add($ui.DiagBanner)
    [void]$as.Body.Children.Add($ui.DiagList)
    [void]$L.Body.Children.Add($as.Root)

    # Ручная починка: одна - кнопкой в строке, несколько - галочками.
    $ui.Checks = @()
    $ui.SelCount = New-Text -Text '' -Size 12 -Color 'Muted' -Margin (0, 0, 10, 0)
    $selAll = New-Button -Text 'Выбрать всё' -Kind Small -OnClick { foreach ($c in $script:SvUi.Checks) { $c.IsChecked = $true } }
    $selNone = New-Button -Text 'Снять' -Kind Small -OnClick { foreach ($c in $script:SvUi.Checks) { $c.IsChecked = $false } }
    $selNone.Margin = New-Thickness 8, 0, 0, 0
    $ui.RunSel = New-Button -Text 'Запустить выбранные' -Icon 'play' -Kind Small -OnClick { Start-RepairSet -Ids @($script:SvUi.Checks | Where-Object { $_.IsChecked } | ForEach-Object { [string]$_.Tag }) }
    $ui.RunSel.Margin = New-Thickness 8, 0, 0, 0
    $sec = New-Section -Title 'Починка вручную' -Right @($ui.SelCount, $selAll, $selNone, $ui.RunSel)
    [void]$sec.Body.Children.Add((New-Text -Text 'Одну починку - кнопкой «Запустить» в её строке. Несколько - отметьте галочками и нажмите «Запустить выбранные»: выполнятся по очереди.' -Size 12 -Color 'Muted' -Wrap -Margin (16, 0, 16, 10)))
    foreach ($t in (Get-RepairTools)) {
        $cb = New-CheckBox -Tag $t.Id -OnChange { Update-RepairSelection }
        $cb.VerticalAlignment = 'Center'; $cb.Margin = New-Thickness 0, 0, 12, 0
        $ui.Checks += , $cb
        $left = New-Stack -Orientation Horizontal -Children @($cb, (New-IconTile -Icon $t.Icon))
        $right = @()
        if ($t.Reboot) { $right += (New-OutlineChip 'перезагрузка') }
        if ($t.Long) { $right += (New-OutlineChip '15-40 мин') }
        $right += (New-Button -Text 'Запустить' -Kind Small -Tag $t.Id -OnClick { Start-Repair -Id $this.Tag })
        $tb = New-TitleBlock -Title $t.Title -Sub $t.Desc
        $tb.Children[1].TextWrapping = 'Wrap'
        [void]$sec.Body.Children.Add((New-Row -Left $left -Main $tb -Right $right))
    }
    [void]$L.Body.Children.Add($sec.Root)

    # Починки «если сломалось»: скрипты из scripts\_fixes, у каждого есть возврат (*.undo.ps1).
    # Полезные настройки Windows (scripts\_extras) - тот же механизм «сделать / вернуть».
    $ui.Fix = @{}
    $allFix = @(Get-FixScripts)
    foreach ($grp in @(@{ Folder = '_fixes'; Title = 'Если что-то сломалось после обновления'; Tip = 'Вернуть как было до исправления' }, @{ Folder = '_extras'; Title = 'Полезные настройки Windows'; Tip = 'Вернуть как было' })) {
        $fixes = @($allFix | Where-Object { $_.Folder -eq $grp.Folder })
        if ($fixes.Count -eq 0) { continue }
        $fs = New-Section -Title $grp.Title
        foreach ($f in $fixes) {
            $st = New-Text -Text '' -Size 11 -Color 'Ok' -Margin (0, 0, 10, 0)
            $st.VerticalAlignment = 'Center'
            $run = New-Button -Text $f.RunText -Kind Small -Tag $f.Id -OnClick { Start-Fix -Id $this.Tag }
            $back = New-Button -Text $f.BackText -Kind Small -Tag $f.Id -ToolTip $grp.Tip -OnClick { Start-Fix -Id $this.Tag -Undo }
            $back.Margin = New-Thickness 8, 0, 0, 0
            $back.IsEnabled = $false
            $ui.Fix[$f.Id] = @{ Status = $st; Undo = $back }
            $tb = New-TitleBlock -Title $f.Name -Sub $f.Desc
            $tb.Children[1].TextWrapping = 'Wrap'
            [void]$fs.Body.Children.Add((New-Row -Left (New-IconTile -Icon $f.Icon) -Main $tb -Right @($st, $run, $back)))
        }
        [void]$L.Body.Children.Add($fs.Root)
    }

    # Классические панели Windows: в Windows 11 до них всё труднее добраться через Параметры.
    $cs = New-Section -Title 'Классические панели Windows'
    [void]$cs.Body.Children.Add((New-Text -Text 'Старые окна настроек, до которых в новых Параметрах не добраться или долго искать.' -Size 12 -Color 'Muted' -Wrap -Margin (16, 0, 16, 10)))
    $cw = New-Object System.Windows.Controls.WrapPanel
    $cw.Margin = New-Thickness 16, 0, 16, 10
    foreach ($c in (Get-ClassicPanels)) {
        $b = New-Button -Text $c.Title -Kind Chip -Tag $c.Id -ToolTip $c.Cmd -OnClick { Open-ClassicPanel -Id $this.Tag }
        [void]$cw.Children.Add($b)
    }
    [void]$cs.Body.Children.Add($cw)
    [void]$L.Body.Children.Add($cs.Root)

    # Расписание
    $ui.MaintToggle = New-Toggle -OnClick { Switch-Maintenance -On ([bool]$this.IsChecked) }
    $ms = New-Section -Title 'Автообслуживание' -Right @($ui.MaintToggle)
    $ui.MaintState = New-Text -Text '' -Size 13 -Color 'Muted' -Wrap -Margin (16, 0, 16, 10)
    [void]$ms.Body.Children.Add($ui.MaintState)
    $opts = New-Stack -Margin (16, 4, 16, 14)
    $dw = New-Object System.Windows.Controls.WrapPanel
    [void]$dw.Children.Add((New-Text -Text 'Дни:' -Size 13 -Color 'Muted' -Margin (0, 0, 10, 8)))
    $names = @('Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'); $vals = @(1, 2, 3, 4, 5, 6, 0)
    for ($i = 0; $i -lt 7; $i++) {
        $b = New-Button -Text $names[$i] -Kind Chip -Tag $vals[$i] -OnClick { $script:SvUi.Days[[int]$this.Tag] = -not $script:SvUi.Days[[int]$this.Tag]; Set-ChipActive -Button $this -Active $script:SvUi.Days[[int]$this.Tag] }
        $ui.Days[$vals[$i]] = $false
        $ui.DayBtns += , $b
        [void]$dw.Children.Add($b)
    }
    [void]$dw.Children.Add((New-Text -Text 'Время:' -Size 13 -Color 'Muted' -Margin (12, 0, 10, 8)))
    $ui.Time = New-TextInput -Text '12:00' -Width 80
    $ui.Time.Margin = New-Thickness 0, 0, 0, 8
    [void]$dw.Children.Add($ui.Time)
    [void]$opts.Children.Add($dw)
    $ui.OptTemp = New-CheckBox -Text 'Временные файлы и отчёты об ошибках (старше 2 дней)' -Checked $true
    $ui.OptBr = New-CheckBox -Text 'Кэши браузеров'
    $ui.OptDef = New-CheckBox -Text 'Обновить базы Защитника' -Checked $true
    $ui.OptRp = New-CheckBox -Text 'Точка восстановления раз в неделю' -Checked $true
    foreach ($c in @($ui.OptTemp, $ui.OptBr, $ui.OptDef, $ui.OptRp)) { $c.Margin = New-Thickness 0, 4, 0, 4; [void]$opts.Children.Add($c) }
    $save = New-Button -Text 'Сохранить расписание' -Kind Small -OnClick { Switch-Maintenance -On $true }
    $save.HorizontalAlignment = 'Left'; $save.Margin = New-Thickness 0, 8, 0, 0
    [void]$opts.Children.Add($save)
    [void]$ms.Body.Children.Add($opts)
    [void]$L.Body.Children.Add($ms.Root)

    # Данные PotatoPC
    $ds = New-Section -Title 'Данные PotatoPC на этом компьютере'
    $ui.DataSub = @{}
    $mkOpen = { param($p) $b = New-Button -Text 'Открыть' -Kind Small -Tag $p -OnClick { if (Test-Path -LiteralPath $this.Tag) { Open-Path $this.Tag } else { Show-Info ('Папки пока нет: ' + $this.Tag) } }; return $b }
    $rows = @(
        @{ Key = 'data'; Icon = 'history'; Title = $(if ($PortableMode) { 'Журнал, история, отчёты (на флешке)' } else { 'Журнал, история, отчёты' }); Path = $DataRoot; Right = @((& $mkOpen $DataRoot)) }
        @{ Key = 'backups'; Icon = 'undo'; Title = 'Резервные копии твиков'; Path = $BackupFolder; Right = @((& $mkOpen $BackupFolder)) }
        @{ Key = 'temp'; Icon = 'trash'; Title = 'Временные файлы'; Path = $WorkFolder; Right = @((& $mkOpen $WorkFolder), (New-Button -Text 'Очистить' -Kind Small -OnClick { Clear-PotatoTemp })) }
        @{ Key = 'app'; Icon = 'box'; Title = 'Папка программы (этот запуск)'; Path = $AppRoot; Right = @((& $mkOpen $AppRoot)) }
    )
    foreach ($r in $rows) {
        $tb = New-TitleBlock -Title $r.Title -Sub $r.Path
        $tb.Children[1].TextWrapping = 'Wrap'
        $ui.DataSub[$r.Key] = $tb.Children[1]
        if ($r.Right.Count -gt 1) { $r.Right[0].Margin = New-Thickness 0, 0, 8, 0 }
        [void]$ds.Body.Children.Add((New-Row -Left (New-IconTile -Icon $r.Icon) -Main $tb -Right $r.Right))
    }
    $kill = New-Button -Text 'Уничтожить все следы PotatoPC' -Icon 'trash' -Kind SmallDanger -OnClick { Remove-PotatoTraces }
    $kill.HorizontalAlignment = 'Left'; $kill.Margin = New-Thickness 16, 10, 16, 14
    [void]$ds.Body.Children.Add($kill)
    [void]$L.Body.Children.Add($ds.Root)

    # Портативная версия
    $ps = New-Section -Title 'Портативная версия для флешки'
    $pt = 'Соберёт папку PotatoPC с файлом «Запустить PotatoPC.cmd». Запускается без интернета - для ПК, где сеть не работает и её надо починить. Журнал и история хранятся на флешке, а не на чужом компьютере.'
    [void]$ps.Body.Children.Add((New-Text -Text $pt -Size 13 -Wrap -Margin (16, 0, 16, 6)))
    [void]$ps.Body.Children.Add((New-Text -Text 'Без интернета работает: твики и откаты, очистка, автозагрузка, починка Windows, пользователи, реестр, защита. Не работает: установка программ, драйверы, тест скорости.' -Size 12 -Color 'Muted' -Wrap -Margin (16, 0, 16, 10)))
    $mkp = New-Button -Text 'Создать на флешке…' -Icon 'save' -Kind Small -OnClick { New-PortableCopy }
    $mkp.HorizontalAlignment = 'Left'; $mkp.Margin = New-Thickness 16, 0, 16, 14
    [void]$ps.Body.Children.Add($mkp)
    [void]$L.Body.Children.Add($ps.Root)
    $script:SvUi = $ui
    Update-RepairSelection
    return $L.Root
}

function Show-Page_service {
    param($Arg)
    $s = Get-MaintenanceState
    $ui = $script:SvUi
    $ui.MaintToggle.IsChecked = $s.On
    if ($s.Config) {
        foreach ($k in @($ui.Days.Keys)) { $ui.Days[$k] = (@($s.Config.Days) -contains $k) }
        $ui.Time.Text = [string]$s.Config.Time
        $ui.OptTemp.IsChecked = [bool]$s.Config.Temp; $ui.OptBr.IsChecked = [bool]$s.Config.Browsers
        $ui.OptDef.IsChecked = [bool]$s.Config.Defender; $ui.OptRp.IsChecked = [bool]$s.Config.RestorePoint
    } elseif (-not ($ui.Days.Values -contains $true)) { $ui.Days[0] = $true }
    foreach ($b in $ui.DayBtns) { Set-ChipActive -Button $b -Active $ui.Days[[int]$b.Tag] }
    $t = if ($s.On) { 'Включено.' } else { 'Выключено. Раз в неделю PotatoPC может сам чистить мусор, обновлять базы Защитника и делать точку восстановления - даже если программу не запускать.' }
    if ($s.Last -and $s.Last.Year -gt 2000) { $t += ' Последний запуск: ' + $s.Last.ToString('dd.MM.yyyy HH:mm') + $(if ($s.Result -eq 0) { ' (успешно)' } else { ' (код ' + $s.Result + ')' }) + '.' }
    if ($s.On -and $s.Next) { $t += ' Следующий: ' + $s.Next.ToString('dd.MM.yyyy HH:mm') + '.' }
    $ui.MaintState.Text = $t
    Update-PotatoDataSizes
    Update-FixStates
}

function Get-FixScripts {
    # Разовые починки (scripts\_fixes) и полезные настройки (scripts\_extras): <имя>.ps1 и
    # возврат <имя>.undo.ps1. Шапка как у твика, плюс # RUN: / # BACK: - надписи на кнопках.
    $list = @()
    foreach ($folder in @('_fixes', '_extras')) {
        $dir = Join-Path $ScriptsFolder $folder
        foreach ($f in @(Get-ChildItem -LiteralPath $dir -Filter '*.ps1' -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -notlike '*.undo.ps1' } | Sort-Object Name)) {
            $h = Read-PluginHeader -Path $f.FullName
            $undo = Join-Path $dir ($f.BaseName + '.undo.ps1')
            $icon = [string]$h['ICON']
            if (-not $script:IconPaths.ContainsKey($icon)) { $icon = 'wrench' }
            $timeout = 300
            if ([string]$h['TIMEOUT'] -match '^\d+$') { $timeout = [int]$h['TIMEOUT'] }
            $extra = $folder -eq '_extras'
            $runText = [string]$h['RUN']; if (-not $runText) { $runText = if ($extra) { 'Включить' } else { 'Исправить' } }
            $backText = [string]$h['BACK']; if (-not $backText) { $backText = if ($extra) { 'Выключить' } else { 'Вернуть' } }
            $list += [pscustomobject]@{
                Id = $f.BaseName; Path = $f.FullName; UndoPath = $(if (Test-Path -LiteralPath $undo) { $undo } else { '' })
                Name = [string]$h['NAME']; Desc = [string]$h['DESC']; Icon = $icon; Check = [string]$h['CHECK']; Timeout = $timeout
                Folder = $folder; RunText = $runText; BackText = $backText; OnText = $(if ($extra) { '✓ включено' } else { '✓ исправлено' })
            }
        }
    }
    return $list
}

function Update-FixStates {
    # Проверки (реестр, планировщик, bcdedit) - в фоне, чтобы вкладка не подвисала.
    $ui = $script:SvUi
    if (-not $ui -or -not $ui.Fix) { return }
    $list = @(Get-FixScripts | Where-Object { $_.Check })
    if ($list.Count -eq 0) { return }
    Start-BgTask -Name 'Проверка настроек' -Silent -Vars @{ P = $list } -Script { Get-PluginStates -Plugins $P } -OnDone {
        param($states)
        $ui = $script:SvUi
        if (-not $states -or -not $ui) { return }
        foreach ($f in @(Get-FixScripts)) {
            $r = $ui.Fix[$f.Id]
            if (-not $r) { continue }
            $on = ($states[$f.Id] -eq $true)
            $r.Status.Text = if ($on) { $f.OnText } else { '' }
            $r.Undo.IsEnabled = $on -and [bool]$f.UndoPath
        }
    } | Out-Null
}

function Start-Fix {
    param([string]$Id, [switch]$Undo)
    $f = @(Get-FixScripts | Where-Object { $_.Id -eq $Id })[0]
    if (-not $f) { return }
    $path = if ($Undo) { $f.UndoPath } else { $f.Path }
    if (-not $path) { return }
    $msg = if ($Undo) { $(if ($f.Folder -eq '_extras') { $f.BackText + '?' } else { 'Вернуть как было?' }) + "`n`n  • " + $f.Name } else { $f.Name + '?' + "`n`n" + $f.Desc }
    if (-not (Show-Confirm -Message $msg -Title 'Обслуживание' -Warning:(-not $Undo -and $f.Folder -ne '_extras'))) { return }
    $p = [pscustomobject]@{ Path = $path; Name = $f.Name; Timeout = $f.Timeout }
    $title = $(if ($Undo) { 'Возврат: ' } else { '' }) + $f.Name
    Start-BgTask -Name $title -Vars @{ P = $p; T = $title } -Script {
        $ok = Invoke-Plugin -Plugin $P
        if ($ok) { Write-Log 'Готово' 'ok' } else { Write-Log 'Не получилось - подробности выше' 'err' }
        Add-History -Kind 'service' -Name $T -Result $(if ($ok) { 'ok' } else { 'fail' })
        return $ok
    } -OnDone { Update-FixStates } | Out-Null
}

function Start-Repair {
    param([string]$Id)
    $t = @(Get-RepairTools | Where-Object { $_.Id -eq $Id })[0]
    if ($Id -eq 'net' -and -not (Show-Confirm -Message 'Сбросить сетевые настройки? Пропадут ручные настройки IP, VPN-адаптеры может понадобиться переустановить. После сброса нужна перезагрузка.' -Warning)) { return }
    if ($Id -eq 'icons' -and -not (Show-Confirm -Message 'Проводник и панель задач перезапустятся на пару секунд. Продолжить?')) { return }
    if ($Id -eq 'wurestore' -and -not (Show-Confirm -Message ("Вернуть Центр обновления Windows?`n`nБудут сняты политики и блокировки, которые его выключают, возвращены службы и сброшен кэш обновлений. Перед этим - точка восстановления и копия реестра (откат в «Истории»). После - перезагрузка.") -Warning)) { return }
    Start-BgTask -Name $t.Title -Vars @{ Id = $Id } -Script { Invoke-RepairTool -Id $Id } | Out-Null
}

function Get-RepairWarnings {
    # Предупреждения к подтверждению сразу для нескольких починок.
    param([string[]]$Ids)
    $w = @()
    if ($Ids -contains 'net') { $w += 'Сброс сети: пропадут ручные настройки IP, VPN-адаптеры может понадобиться переустановить.' }
    if ($Ids -contains 'icons') { $w += 'Проводник и панель задач перезапустятся на пару секунд.' }
    if ($Ids -contains 'sfcdism') { $w += 'Проверка системных файлов идёт 15-40 минут.' }
    if (@(Get-RepairTools | Where-Object { $Ids -contains $_.Id -and $_.Reboot }).Count) { $w += 'После выполнения нужна перезагрузка.' }
    return , $w
}

function Update-RepairSelection {
    $ui = $script:SvUi
    if (-not $ui -or -not $ui.RunSel) { return }
    $n = @($ui.Checks | Where-Object { $_.IsChecked }).Count
    $ui.SelCount.Text = 'выбрано: ' + $n + ' из ' + $ui.Checks.Count
    Set-ButtonText -Button $ui.RunSel -Text ('Запустить выбранные (' + $n + ')')
    $ui.RunSel.IsEnabled = ($n -gt 0)
}

function Start-RepairSet {
    param([string[]]$Ids)
    $Ids = @($Ids | Where-Object { $_ })
    if (-not $Ids.Count) { return }
    if ($Ids.Count -eq 1) { Start-Repair -Id $Ids[0]; return }
    $tools = @(Get-RepairTools | Where-Object { $Ids -contains $_.Id })
    $msg = 'Запустить по очереди:' + "`n" + (($tools | ForEach-Object { '  • ' + $_.Title }) -join "`n")
    $w = Get-RepairWarnings -Ids $Ids
    if ($w.Count) { $msg += "`n`n" + ($w -join "`n") }
    if (-not (Show-Confirm -Message $msg -Title 'Починка Windows' -Warning:($Ids -contains 'net'))) { return }
    $order = @($tools | ForEach-Object { $_.Id })
    Start-BgTask -Name ('Починка: ' + $order.Count + ' шт.') -Vars @{ Ids = $order } -Script {
        $i = 0; $bad = @()
        foreach ($id in $Ids) {
            if (Test-JobCancel) { break }
            $t = @(Get-RepairTools | Where-Object { $_.Id -eq $id })[0]
            Set-JobProgress -Value ($i / $Ids.Count) -Status $t.Title
            Write-Log ($t.Title) 'head'
            if (-not (Invoke-RepairTool -Id $id)) { $bad += $t.Title }
            $i++
        }
        if ($bad.Count) { Write-Log ('Не всё получилось: ' + ($bad -join ', ') + ' - подробности выше') 'warn' } else { Write-Log 'Все выбранные починки выполнены' 'ok' }
    } | Out-Null
}

$script:SvDiag = @()
$script:SvDiagState = ''

function Start-AutoRepair {
    $ui = $script:SvUi
    if ($script:SvDiagState -eq 'scan' -or $script:SvDiagState -eq 'fix') { return }
    if ($script:CurrentPage -ne 'service') { Show-Page 'service' }
    $script:SvDiagState = 'scan'
    Show-DiagResults
    Start-BgTask -Name 'Диагностика Windows' -Script { Get-RepairDiagnosis } -OnDone {
        param($Result, $Err)
        $script:SvDiagState = 'found'
        $script:SvDiag = @($Result)
        if ($Err) { Write-Log ('Диагностика: ' + $Err) 'err' }
        Show-DiagResults
    } | Out-Null
}

function Start-AutoFix {
    $fix = @($script:SvDiag | Where-Object { $_.Fix -and $_.Level -ne 'ok' -and $_.Level -ne 'skip' })
    if (-not $fix.Count) { return }
    $ids = @($fix | ForEach-Object { $_.Fix } | Select-Object -Unique)
    $msg = 'Починить найденное:' + "`n" + (($fix | ForEach-Object { '  • ' + $_.Title + ': ' + $_.Text }) -join "`n") + "`n`nПеред починкой будет создана точка восстановления."
    $w = Get-RepairWarnings -Ids $ids
    if ($w.Count) { $msg += "`n" + ($w -join "`n") }
    if (-not (Show-Confirm -Message $msg -Title 'Починить Windows' -Warning:($ids -contains 'net'))) { return }
    $areas = @($fix | ForEach-Object { $_.Area } | Select-Object -Unique)
    $script:SvDiagState = 'fix'
    Show-DiagResults
    Start-BgTask -Name 'Починка найденного' -Vars @{ Ids = $ids; Areas = $areas } -Script {
        [void](New-RestorePoint -Description 'PotatoPC: перед авто-починкой')
        foreach ($id in $Ids) {
            if (Test-JobCancel) { break }
            $t = @(Get-RepairTools | Where-Object { $_.Id -eq $id })[0]
            Write-Log ($t.Title) 'head'
            [void](Invoke-RepairTool -Id $id)
        }
        # Сеть после сброса заработает только после перезагрузки - перепроверять её бессмысленно.
        $re = @($Areas | Where-Object { $_ -ne 'net' -or $Ids -notcontains 'net' })
        Write-Log 'Проверяю ещё раз то, что чинил...' 'head'
        return @{ After = $(if ($re.Count) { Get-RepairDiagnosis -Only $re } else { @() }); Ids = $Ids }
    } -OnDone {
        param($Result, $Err)
        $after = @(); if ($Result) { $after = @($Result.After) }
        $new = @()
        foreach ($d in $script:SvDiag) {
            $a = @($after | Where-Object { $_.Area -eq $d.Area })[0]
            if ($a) { $a.Was = $d.Level; $new += $a }
            elseif ($d.Area -eq 'net' -and $Result -and @($Result.Ids) -contains 'net') { $d.Level = 'warn'; $d.Text = 'Сеть сброшена - перезагрузите компьютер'; $d.Fix = ''; $new += $d }
            else { $new += $d }
        }
        $script:SvDiag = $new
        $script:SvDiagState = 'done'
        Show-DiagResults
    } | Out-Null
}

function Show-DiagResults {
    $ui = $script:SvUi
    if (-not $ui -or -not $ui.DiagList) { return }
    $ui.DiagBanner.Children.Clear(); $ui.DiagList.Children.Clear()
    $st = $script:SvDiagState
    $ui.DiagBtn.IsEnabled = ($st -ne 'scan' -and $st -ne 'fix')
    Set-ButtonText -Button $ui.DiagBtn -Text $(if ($st -eq 'found' -or $st -eq 'done') { 'Проверить заново' } else { 'Проверить и починить' })
    if (-not $st) { return }
    if ($st -eq 'scan') {
        [void]$ui.DiagBanner.Children.Add((New-Hint -Text 'Проверяю: интернет, звук, время, обновления, печать, диск, устройства, системные файлы. Обычно это 1-2 минуты, пока ничего не меняется.' -Kind 'info' -Margin (0, 0, 0, 14)))
        return
    }
    $list = @($script:SvDiag)
    $fixable = @($list | Where-Object { $_.Fix -and $_.Level -ne 'ok' -and $_.Level -ne 'skip' })
    $manual = @($list | Where-Object { -not $_.Fix -and ($_.Level -eq 'bad' -or $_.Level -eq 'warn') })
    if ($st -eq 'fix') {
        [void]$ui.DiagBanner.Children.Add((New-Hint -Text 'Чиню найденное, потом проверю ещё раз. Ход работы - в журнале внизу.' -Kind 'info' -Margin (0, 0, 0, 14)))
    } elseif ($st -eq 'done') {
        $fixed = @($list | Where-Object { $_.Was -and $_.Was -ne 'ok' -and $_.Level -eq 'ok' })
        $still = @($list | Where-Object { $_.Was -and $_.Level -ne 'ok' -and $_.Level -ne 'skip' })
        $t = if ($fixed.Count) { 'Починено: ' + (($fixed | ForEach-Object { $_.Title }) -join ', ') + '.' } else { '' }
        if ($still.Count) { $t += $(if ($t) { ' ' } else { '' }) + 'Не получилось: ' + (($still | ForEach-Object { $_.Title }) -join ', ') + ' - подробности в журнале и подсказки ниже.' }
        if (-not $t) { $t = 'Готово.' }
        $t += ' Всё записано в «Историю».'
        [void]$ui.DiagBanner.Children.Add((New-Hint -Text $t -Kind $(if ($still.Count) { 'warn' } else { 'ok' }) -Margin (0, 0, 0, 14)))
    } elseif ($fixable.Count) {
        $g = New-Object System.Windows.Controls.DockPanel
        $b = New-Button -Text $(if ($fixable.Count -eq 1) { 'Починить: ' + $fixable[0].Title.ToLower() } else { 'Починить найденное (' + $fixable.Count + ')' }) -Icon 'wrench' -Kind Primary -OnClick { Start-AutoFix }
        $b.VerticalAlignment = 'Center'; $b.Margin = New-Thickness 16, 0, 0, 0
        [System.Windows.Controls.DockPanel]::SetDock($b, 'Right')
        [void]$g.Children.Add($b)
        $txt = 'Найдено проблем: ' + ($fixable.Count + $manual.Count) + '. Починю: ' + (($fixable | ForEach-Object { $_.Title }) -join ', ') + '. Остальное не трогаю.'
        if ($manual.Count) { $txt += ' Ещё ' + $manual.Count + ' - только руками, подсказки в списке.' }
        [void]$g.Children.Add((New-Text -Text $txt -Size 13 -Wrap))
        [void]$ui.DiagBanner.Children.Add((New-Card -Child $g -Padding (16, 12, 16, 12) -Margin (0, 0, 0, 14) -Background 'BadDim' -Border '#5A2626'))
    } elseif ($manual.Count) {
        [void]$ui.DiagBanner.Children.Add((New-Hint -Text ('Автоматически чинить нечего, но есть что сделать руками: ' + (($manual | ForEach-Object { $_.Title }) -join ', ') + '. Подсказки в списке.') -Kind 'warn' -Margin (0, 0, 0, 14)))
    } else {
        [void]$ui.DiagBanner.Children.Add((New-Hint -Text 'Всё в порядке. Если что-то всё равно не работает - выберите починку вручную ниже.' -Kind 'ok' -Margin (0, 0, 0, 14)))
    }
    $pages = @{ network = 'Сеть'; drivers = 'Драйверы'; clean = 'Очистка' }
    foreach ($d in $list) {
        $map = @{ ok = @('check', 'Ok'); bad = @('x', 'Bad'); warn = @('warn', 'Warn'); skip = @('ban', 'Muted') }
        $m = $map[[string]$d.Level]; if (-not $m) { $m = $map.skip }
        if ($st -eq 'fix' -and $d.Fix -and $d.Level -ne 'ok' -and $d.Level -ne 'skip') { $m = @('refresh', 'Accent') }
        $res = New-Text -Text $(if ($st -eq 'fix' -and $m[0] -eq 'refresh') { 'чиню…' } else { [string]$d.Text }) -Size 12 -Color $m[1] -Wrap
        $res.MaxWidth = 380; $res.TextAlignment = 'Right'
        $right = @($res)
        if ($d.Page -and $d.Level -ne 'ok' -and $pages.ContainsKey([string]$d.Page)) {
            $right += (New-Button -Text ('Открыть «' + $pages[[string]$d.Page] + '»') -Kind Small -Tag ([string]$d.Page) -OnClick { Show-Page $this.Tag })
        }
        [void]$ui.DiagList.Children.Add((New-Row -Left (New-IconTile -Icon $m[0] -Color $m[1] -Size 30) -Main (New-TitleBlock -Title ([string]$d.Title) -Sub ([string]$d.How)) -Right $right))
    }
}

function Switch-Maintenance {
    param([bool]$On)
    $ui = $script:SvUi
    if (-not $On) {
        Start-BgTask -Name 'Автообслуживание' -Script { Unregister-Maintenance; Write-Log 'Автообслуживание выключено' 'ok' } -OnDone { Show-Page_service } | Out-Null
        return
    }
    $days = @($ui.Days.Keys | Where-Object { $ui.Days[$_] })
    if ($days.Count -eq 0) { Show-Info 'Выберите хотя бы один день.'; $ui.MaintToggle.IsChecked = $false; return }
    $time = ([string]$ui.Time.Text).Trim()
    if ($time -notmatch '^([01]?\d|2[0-3]):[0-5]\d$') { Show-Info 'Время в формате ЧЧ:ММ, например 12:00'; $ui.MaintToggle.IsChecked = $false; return }
    if ($time.Length -eq 4) { $time = '0' + $time }
    $cfg = [ordered]@{ Days = $days; Time = $time; Temp = [bool]$ui.OptTemp.IsChecked; Browsers = [bool]$ui.OptBr.IsChecked; Defender = [bool]$ui.OptDef.IsChecked; RestorePoint = [bool]$ui.OptRp.IsChecked }
    Start-BgTask -Name 'Автообслуживание' -Vars @{ Cfg = $cfg } -Script { Register-Maintenance -Config $Cfg; Write-Log 'Автообслуживание включено' 'ok' } -OnDone { Show-Page_service } | Out-Null
}

# --- Данные PotatoPC: папки, временные файлы, полное удаление ---

function Test-ContainsAppRoot {
    # Папка - это папка программы или содержит её (её нельзя удалять, пока программа открыта).
    param([string]$Path)
    $a = ([string]$AppRoot).TrimEnd('\'); $p = $Path.TrimEnd('\')
    return ($a.Equals($p, [System.StringComparison]::OrdinalIgnoreCase) -or $a.StartsWith($p + '\', [System.StringComparison]::OrdinalIgnoreCase))
}

function Get-PotatoTempItems {
    # %TEMP%\PotatoPC и копии, которые оставляет каждый запуск по ссылке (PotatoPC-run-*).
    # Папку текущего запуска без -IncludeCurrent не возвращаем - она занята.
    param([switch]$IncludeCurrent)
    $out = @()
    if (Test-Path -LiteralPath $WorkFolder) { $out += $WorkFolder }
    foreach ($d in @(Get-ChildItem -LiteralPath $env:TEMP -Directory -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -like 'PotatoPC-run-*' -or $_.Name -like 'PotatoPC-link-*' -or $_.Name -like 'PotatoPC-cache-*' })) {
        if (-not $IncludeCurrent -and (Test-ContainsAppRoot $d.FullName)) { continue }
        $out += $d.FullName
    }
    # Без запятой: вызывать как @(Get-PotatoTempItems).
    return $out
}

function Clear-OldPotatoRuns {
    # Фон, при старте. Каждый запуск по ссылке оставляет в TEMP свою копию программы -
    # убираем копии старше трёх дней. $Lock (открытый файл in-use.lock) отмечает копию,
    # из которой программа работает сейчас: чужую занятую копию не трогаем.
    foreach ($t in @(Get-PotatoTempItems)) {
        if ($t -eq $WorkFolder) { continue }
        try {
            if ((Get-Item -LiteralPath $t -Force -ErrorAction Stop).CreationTime -gt (Get-Date).AddDays(-3)) { continue }
            $lock = Join-Path $t 'in-use.lock'
            if (Test-Path -LiteralPath $lock) { [System.IO.File]::Delete($lock) }
            Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction Stop
        } catch {}
    }
}

function Start-PotatoRunCleanup {
    $run = Split-Path ([string]$AppRoot).TrimEnd('\') -Parent
    if ((Split-Path $run -Leaf) -like 'PotatoPC-run-*') {
        try { $script:RunLock = [System.IO.File]::Open((Join-Path $run 'in-use.lock'), 'OpenOrCreate', 'ReadWrite', 'None') } catch {}
    }
    Start-BgTask -Name 'Старые копии PotatoPC' -Silent -Script { Clear-OldPotatoRuns } | Out-Null
}

function Update-PotatoDataSizes {
    $ui = $script:SvUi
    if (-not $ui -or -not $ui.DataSub) { return }
    Start-BgTask -Name 'Размер данных PotatoPC' -Silent -Script {
        $tmp = @(Get-PotatoTempItems)
        $tb = 0.0; foreach ($t in $tmp) { $tb += Get-FolderBytes $t }
        $data = Get-FolderBytes $DataRoot
        if (-not $PortableMode) { $data -= Get-FolderBytes $BackupFolder }
        return @{ data = $data; backups = (Get-FolderBytes $BackupFolder); temp = $tb; runs = @($tmp | Where-Object { $_ -ne $WorkFolder }).Count; app = (Get-FolderBytes $AppRoot) }
    } -OnDone {
        param($Result, $Err)
        $ui = $script:SvUi
        if (-not $Result -or -not $ui) { return }
        $sz = { param($b) if ($b -gt 0) { Format-Size $b } else { 'пусто' } }
        $ui.DataSub['data'].Text = $DataRoot + ' · ' + (& $sz $Result.data)
        $ui.DataSub['backups'].Text = $BackupFolder + ' · ' + (& $sz $Result.backups)
        $ui.DataSub['temp'].Text = $WorkFolder + $(if ($Result.runs) { ' и старые копии запуска по ссылке: ' + $Result.runs } else { '' }) + ' · ' + (& $sz $Result.temp)
        $ui.DataSub['app'].Text = $AppRoot + ' · ' + (& $sz $Result.app)
    } | Out-Null
}

function Clear-PotatoTemp {
    Start-BgTask -Name 'Временные файлы PotatoPC' -Script {
        $n = 0; $busy = 0
        foreach ($t in @(Get-PotatoTempItems)) {
            if ($t -eq $WorkFolder) {
                foreach ($c in @(Get-ChildItem -LiteralPath $t -Force -ErrorAction SilentlyContinue)) { try { Remove-Item -LiteralPath $c.FullName -Recurse -Force -ErrorAction Stop; $n++ } catch { $busy++ } }
            } else {
                try { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction Stop; $n++ } catch { $busy++ }
            }
        }
        Write-Log ('Временные файлы PotatoPC: удалено ' + $n + $(if ($busy) { ', занято и пропущено: ' + $busy } else { '' })) 'ok'
    } -OnDone { Update-PotatoDataSizes } | Out-Null
}

function Remove-PotatoTraces {
    $pd = Join-Path $env:ProgramData 'PotatoPC'
    $ps = Get-ProfileState
    $keepProf = (@($ps.Moves).Count -gt 0) -or (Test-Path -LiteralPath (Get-ProfileMoveFolder))
    $tmpRoot = $env:TEMP.TrimEnd('\') + '\'
    $inTemp = ([string]$AppRoot).StartsWith($tmpRoot, [System.StringComparison]::OrdinalIgnoreCase)
    $msg = "Удалить с этого компьютера всё, что оставил PotatoPC:`n  • журнал, историю, отчёты и настройки`n  • кэш и временные файлы, старые копии запуска по ссылке`n  • задачу автообслуживания"
    if ($inTemp) { $msg += "`n  • саму программу (" + $AppRoot + ') - после её закрытия' }
    if ($PortableMode) { $msg += "`n`nДанные на флешке (" + $DataRoot + ') не трогаются.' }
    $msg += "`n`nПрименённые твики и установленные программы останутся как есть."
    if ($keepProf) { $msg += "`n`nЗаписи о переносе профилей на другой диск (profiles.json) сохранятся: без них перенос и возврат файлов после переустановки Windows не сработают." }
    if (-not (Show-Confirm -Message $msg -Title 'Уничтожить следы' -Warning)) { return }
    $withBackups = Show-Confirm -Message ("Удалить и резервные копии твиков (" + $BackupFolder + ")?`n`nБез них откат некоторых твиков (файл подкачки, UAC, гость, PUA) вернёт заводские настройки, а не ваши прежние.") -Title 'Резервные копии' -Warning
    Start-BgTask -Name 'Удаление следов' -Vars @{ Wb = $withBackups; KeepProf = $keepProf; Pd = $pd } -Script {
        Unregister-Maintenance
        $targets = @(Get-PotatoTempItems -IncludeCurrent)
        $targets += (Join-Path $env:LOCALAPPDATA 'PotatoPC')
        if ($PortableMode) { $targets += $BackupFolder }
        foreach ($c in @(Get-ChildItem -LiteralPath $Pd -Force -ErrorAction SilentlyContinue)) {
            if ($KeepProf -and ($c.Name -eq 'profiles.json' -or $c.Name -eq 'profile-move')) { continue }
            $targets += $c.FullName
        }
        if (-not $Wb) { $targets = @($targets | Where-Object { $_ -ne $BackupFolder }) }
        $later = @()
        foreach ($t in $targets) {
            if (-not $t -or -not (Test-Path -LiteralPath $t)) { continue }
            if (Test-ContainsAppRoot $t) { $later += $t; continue }
            try { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction Stop; Write-Log ('Удалено: ' + $t) } catch { $later += $t }
        }
        # Журнал и настройки окна пишутся до самого закрытия, папка программы занята -
        # их удаляет отдельный скрытый процесс, когда PotatoPC закроется.
        if (-not $PortableMode) { $later += @($LogFolder, $HistoryPath, $SettingsPath, $UIStatePath) }
        $later = @($later | Where-Object { $_ } | Select-Object -Unique)
        $q = { param($s) "'" + ($s -replace "'", "''") + "'" }
        $list = ($later | ForEach-Object { & $q $_ }) -join ','
        $cmd = 'Wait-Process -Id ' + $PID + ' -ErrorAction SilentlyContinue; Start-Sleep -Seconds 2; ' +
               'foreach ($p in @(' + $list + ')) { for ($i = 0; $i -lt 5 -and (Test-Path -LiteralPath $p); $i++) { Remove-Item -LiteralPath $p -Recurse -Force -ErrorAction SilentlyContinue; if (Test-Path -LiteralPath $p) { Start-Sleep -Seconds 2 } } }; ' +
               '$r = ' + (& $q $Pd) + '; if ((Test-Path -LiteralPath $r) -and -not (Get-ChildItem -LiteralPath $r -Force -ErrorAction SilentlyContinue)) { Remove-Item -LiteralPath $r -Force -ErrorAction SilentlyContinue }'
        $enc = [Convert]::ToBase64String([System.Text.Encoding]::Unicode.GetBytes($cmd))
        Start-Process -FilePath (Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe') -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -EncodedCommand ' + $enc) -WindowStyle Hidden
        Write-Log ('Следы PotatoPC удалены. После закрытия программы удалится остальное: ' + $later.Count + ' шт.') 'ok'
        return $true
    } -OnDone {
        param($Result, $Err)
        if ($Result -and (Show-Confirm -Message 'Почти всё удалено. Журнал этого запуска и папка программы удалятся, когда PotatoPC закроется. Закрыть сейчас?' -Title 'Уничтожить следы')) { $script:Window.Close() }
    } | Out-Null
}

# --- Портативная версия для флешки ---

function Export-PortableCopy {
    # Копирует программу в $Dest (файлы из SHA256SUMS + все скрипты, включая плагины
    # пользователя), включает портативный режим и кладёт файл запуска.
    # Папка data на флешке (журнал, история) при обновлении сохраняется.
    param([Parameter(Mandatory)][string]$Dest)
    $src = ([string]$AppRoot).TrimEnd('\')
    $rel = @()
    $man = Join-Path $src 'SHA256SUMS'
    if (Test-Path -LiteralPath $man) {
        $rel += 'SHA256SUMS'
        foreach ($line in [System.IO.File]::ReadAllLines($man)) { if ($line -match '^[0-9A-Fa-f]{64}  (.+)$') { $rel += $Matches[1].Replace('/', '\') } }
    } else {
        foreach ($f in @('menu.ps1', 'apps.json', 'LICENSE', 'README.md')) { $rel += $f }
        foreach ($d in @('core', 'pages', 'assets', 'cleaner')) { foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path $src $d) -Recurse -File -Force -ErrorAction SilentlyContinue)) { $rel += $f.FullName.Substring($src.Length + 1) } }
    }
    foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path $src 'scripts') -Recurse -File -Force -ErrorAction SilentlyContinue)) { $rel += $f.FullName.Substring($src.Length + 1) }
    $rel = @($rel | Select-Object -Unique)

    if (-not (Test-Path -LiteralPath $Dest)) { New-Item -ItemType Directory -Path $Dest -Force -ErrorAction Stop | Out-Null }
    # Старая копия программы убирается целиком, чтобы не осталось файлов, удалённых в новой версии.
    foreach ($d in @('core', 'pages', 'scripts', 'assets', 'cleaner', 'docs')) {
        $p = Join-Path $Dest $d
        if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Recurse -Force -ErrorAction Stop }
    }
    $n = 0; $miss = @()
    foreach ($r in $rel) {
        $from = Join-Path $src $r
        if (-not (Test-Path -LiteralPath $from)) { $miss += $r; continue }
        $to = Join-Path $Dest $r
        $dir = Split-Path $to -Parent
        if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force -ErrorAction Stop | Out-Null }
        Copy-Item -LiteralPath $from -Destination $to -Force -ErrorAction Stop
        try { Unblock-File -LiteralPath $to -ErrorAction SilentlyContinue } catch {}
        $n++
        if (Test-JobCancel) { return $null }
    }
    if ($miss.Count) { Write-Log ('Нет в папке программы, пропущено: ' + (($miss | Select-Object -First 5) -join ', ')) 'warn' }
    [System.IO.File]::WriteAllText((Join-Path $Dest 'portable.txt'), "Этот файл включает портативный режим PotatoPC: журнал, история и отчёты хранятся в папке data рядом с программой.`r`n", (New-Object System.Text.UTF8Encoding($true)))
    $cmd = "@echo off`r`n" +
           "rem PotatoPC portable: runs offline, data is kept in the data folder next to this file.`r`n" +
           "start `"`" `"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe`" -STA -NoProfile -ExecutionPolicy Bypass -File `"%~dp0menu.ps1`"`r`n"
    [System.IO.File]::WriteAllText((Join-Path $Dest 'Запустить PotatoPC.cmd'), $cmd, (New-Object System.Text.ASCIIEncoding))
    Write-Log ('Портативная версия собрана: ' + $Dest + ' (файлов: ' + $n + ')') 'ok'
    Add-History -Kind 'service' -Name ('Портативная версия: ' + $Dest)
    return $Dest
}

function New-PortableCopy {
    Add-Type -AssemblyName System.Windows.Forms
    $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
    $dlg.Description = 'Куда сохранить портативный PotatoPC? Выберите флешку или папку - внутри появится папка PotatoPC.'
    $dlg.ShowNewFolderButton = $true
    try { $removable = @([System.IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq 'Removable' -and $_.IsReady }); if ($removable.Count) { $dlg.SelectedPath = $removable[0].RootDirectory.FullName } } catch {}
    if ($dlg.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK -or -not $dlg.SelectedPath) { return }
    $base = $dlg.SelectedPath
    $dest = if ((Split-Path $base -Leaf) -eq 'PotatoPC' -and (Test-Path -LiteralPath (Join-Path $base 'menu.ps1'))) { $base } else { Join-Path $base 'PotatoPC' }
    $a = ([string]$AppRoot).TrimEnd('\'); $d = $dest.TrimEnd('\')
    if ($a.Equals($d, [System.StringComparison]::OrdinalIgnoreCase) -or $d.StartsWith($a + '\', [System.StringComparison]::OrdinalIgnoreCase) -or $a.StartsWith($d + '\', [System.StringComparison]::OrdinalIgnoreCase)) {
        Show-Info 'Это папка, из которой сейчас запущен PotatoPC. Выберите другое место.' -Icon 'Warning'; return
    }
    if (Test-Path -LiteralPath $dest) {
        if (Test-Path -LiteralPath (Join-Path $dest 'menu.ps1')) {
            if (-not (Show-Confirm -Message ('В ' + $dest + " уже есть PotatoPC. Обновить его до этой версии?`n`nЖурнал и история на флешке (папка data) сохранятся."))) { return }
        } elseif (@(Get-ChildItem -LiteralPath $dest -Force -ErrorAction SilentlyContinue).Count) {
            if (-not (Show-Confirm -Message ('Папка ' + $dest + ' уже есть и в ней что-то лежит. Положить PotatoPC туда?') -Warning)) { return }
        }
    }
    try {
        $drv = New-Object System.IO.DriveInfo ([System.IO.Path]::GetPathRoot($dest))
        if ($drv.IsReady -and $drv.AvailableFreeSpace -lt 20MB) { Show-Info ('На ' + $drv.Name + ' меньше 20 МБ свободного места.') -Icon 'Warning'; return }
    } catch {}
    Start-BgTask -Name 'Портативная версия' -Vars @{ Dest = $dest } -Script { Export-PortableCopy -Dest $Dest } -OnDone {
        param($Result, $Err)
        if ($Err) { Show-Info ('Не получилось собрать портативную версию: ' + $Err) -Icon 'Warning'; return }
        if ($Result -and (Show-Confirm -Message ("Готово: " + $Result + "`n`nНа другом ПК откройте эту папку и запустите «Запустить PotatoPC.cmd». Интернет не нужен.`n`nОткрыть папку?"))) { Open-Path $Result }
    } | Out-Null
}
