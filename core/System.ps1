# PotatoPC v7 - сведения о системе, проверки, оценка.
# Все функции здесь рассчитаны на фоновый поток (CIM/реестр/диск).

function Get-SystemDriveInfo {
    $r = @{ Letter = ($env:SystemDrive).TrimEnd(':'); Total = 0.0; Free = 0.0; Media = 'Неизвестно'; Bus = ''; Model = '' }
    try {
        $ld = Get-CimInstance Win32_LogicalDisk -Filter ("DeviceID='" + $env:SystemDrive + "'") -ErrorAction Stop
        $r.Total = [double]$ld.Size; $r.Free = [double]$ld.FreeSpace
    } catch {}
    try {
        $part = Get-Partition -DriveLetter $r.Letter -ErrorAction Stop | Select-Object -First 1
        $pd = Get-PhysicalDisk -ErrorAction Stop | Where-Object { [string]$_.DeviceId -eq [string]$part.DiskNumber } | Select-Object -First 1
        if ($pd) {
            $r.Model = [string]$pd.FriendlyName
            $r.Bus = [string]$pd.BusType
            $m = [string]$pd.MediaType
            $r.Media = switch ($m) { 'SSD' { 'SSD' } 'HDD' { 'HDD' } default { if ($r.Bus -eq 'NVMe') { 'SSD' } else { 'Неизвестно' } } }
            if ($r.Bus -eq 'NVMe') { $r.Media = 'SSD NVMe' }
        }
    } catch {}
    return $r
}

function Get-SystemSummary {
    $s = @{
        Cpu = ''; Cores = 0; Threads = 0; CpuLoad = 0; RamTotal = 0.0; RamFree = 0.0
        Uptime = 0.0; Manufacturer = ''; Model = ''; Serial = ''; Os = $WinInfo.Name; Build = $WinInfo.Build
        Gpus = @(); HasBattery = $false; Disk = (Get-SystemDriveInfo); IsLaptop = $false
    }
    try {
        $cpu = @(Get-CimInstance Win32_Processor -ErrorAction Stop)
        $s.Cpu = (([string]$cpu[0].Name) -replace '\(R\)|\(TM\)|\(tm\)', '' -replace '\s+CPU\s+@.*$', '' -replace '\s+', ' ').Trim()
        $s.Cores = [int](($cpu | Measure-Object NumberOfCores -Sum).Sum)
        $s.Threads = [int](($cpu | Measure-Object NumberOfLogicalProcessors -Sum).Sum)
        $s.CpuLoad = [int](($cpu | Measure-Object LoadPercentage -Average).Average)
    } catch {}
    try {
        $os = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
        $s.RamTotal = [double]$os.TotalVisibleMemorySize * 1KB
        $s.RamFree = [double]$os.FreePhysicalMemory * 1KB
        $s.Uptime = ((Get-Date) - $os.LastBootUpTime).TotalSeconds
    } catch {}
    try {
        $cs = Get-CimInstance Win32_ComputerSystem -ErrorAction Stop
        $s.Manufacturer = ([string]$cs.Manufacturer).Trim()
        $s.Model = ([string]$cs.Model).Trim()
        if ($cs.TotalPhysicalMemory) { $s.RamTotal = [double]$cs.TotalPhysicalMemory }
        $s.IsLaptop = ([int]$cs.PCSystemType -eq 2)
    } catch {}
    try { $s.Serial = ([string](Get-CimInstance Win32_BIOS -ErrorAction Stop).SerialNumber).Trim() } catch {}
    try {
        $s.Gpus = @(Get-CimInstance Win32_VideoController -ErrorAction Stop | Where-Object { $_.Name -notmatch '(?i)basic display|remote|virtual|mirage|parsec' } | ForEach-Object {
            @{ Name = [string]$_.Name; Driver = [string]$_.DriverVersion; Date = $(try { [datetime]$_.DriverDate } catch { $null })
               Discrete = ([string]$_.Name -match '(?i)nvidia|geforce|quadro|radeon\s*(rx|pro|r[5-9]|hd\s*[5-9]\d{3})|arc\s*a\d') -and ([string]$_.Name -notmatch '(?i)radeon\(tm\)\s*graphics$|vega\s*\d+\s*graphics') }
        })
    } catch {}
    try { $s.HasBattery = @(Get-CimInstance Win32_Battery -ErrorAction Stop).Count -gt 0 } catch {}
    if ($s.HasBattery) { $s.IsLaptop = $true }
    return $s
}

function Get-DesktopUser {
    # Чей рабочий стол открыт в этом сеансе: владелец explorer.exe. $null - не узнать.
    try {
        $sid = [System.Diagnostics.Process]::GetCurrentProcess().SessionId
        foreach ($p in @(Get-CimInstance Win32_Process -Filter ("Name='explorer.exe' AND SessionId=" + $sid) -ErrorAction Stop)) {
            $o = Invoke-CimMethod -InputObject $p -MethodName GetOwnerSid -ErrorAction Stop
            if (-not $o.Sid) { continue }
            $n = Invoke-CimMethod -InputObject $p -MethodName GetOwner -ErrorAction SilentlyContinue
            return @{ Sid = [string]$o.Sid; Name = $(if ($n -and $n.User) { [string]$n.User } else { [string]$o.Sid }) }
        }
    } catch {}
    return $null
}

function Get-OtherUserWarning {
    # Обычный сотрудник вошёл в Windows, а в окне UAC ввели пароль администратора: PotatoPC
    # работает от администратора, и всё из HKCU запишется ему, а не сотруднику.
    param($Desktop = (Get-DesktopUser), $Me = [System.Security.Principal.WindowsIdentity]::GetCurrent())
    if (-not $Desktop -or $Desktop.Sid -eq [string]$Me.User) { return '' }
    return ('ВНИМАНИЕ: в Windows вошёл «' + $Desktop.Name + '», а PotatoPC запущен от «' + $Me.Name + '». Личные настройки (Пуск, Проводник, реклама, эффекты, мышь) применятся к «' + $Me.Name + '», а не к «' + $Desktop.Name + '». Общие настройки ПК применятся как обычно. Чтобы настроить всё, временно дайте «' + $Desktop.Name + '» права администратора и запустите PotatoPC из этой учётной записи.')
}

function Get-OtherUserHint {
    # То же для страниц, которые работают с личными данными: короткая плашка сверху.
    param($Desktop = (Get-DesktopUser), $Me = [System.Security.Principal.WindowsIdentity]::GetCurrent())
    if (-not $Desktop -or $Desktop.Sid -eq [string]$Me.User) { return '' }
    return ('В Windows вошёл «' + $Desktop.Name + '», а PotatoPC запущен от «' + $Me.Name + '». Личные файлы, программы и настройки здесь - «' + $Me.Name + '», у «' + $Desktop.Name + '» они не изменятся. Общее для всего компьютера работает как обычно.')
}

# --- Копия настроек сети и файла hosts (откат из «Истории») ---

function Save-NetSnapshot {
    # Адреса, шлюз и DNS, заданные вручную, по каждому адаптеру. Читаем реестр: там они есть
    # и у отключённых адаптеров. Возвращает путь к копии, '' - не сохранилась.
    try {
        $list = @()
        foreach ($a in @(Get-NetAdapter -ErrorAction Stop)) {
            $p = Get-ItemProperty -LiteralPath ('HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\' + [string]$a.InterfaceGuid) -ErrorAction SilentlyContinue
            if (-not $p) { continue }
            # Windows иногда хранит один и тот же адрес десятки раз (общий доступ к интернету).
            $ips = @(); $masks = @()
            for ($i = 0; $i -lt @($p.IPAddress).Count; $i++) {
                $ip = [string]@($p.IPAddress)[$i]
                if (-not $ip -or $ip -eq '0.0.0.0' -or $ips -contains $ip) { continue }
                $ips += $ip; $masks += [string]@($p.SubnetMask)[$i]
            }
            $list += @{
                Name = [string]$a.Name; Guid = [string]$a.InterfaceGuid; Dhcp = ([int]$p.EnableDHCP -eq 1)
                Ip = $ips; Mask = $masks
                Gateway = @($p.DefaultGateway | Where-Object { $_ -and $_ -ne '0.0.0.0' }); Dns = @(([string]$p.NameServer) -split '[,\s]+' | Where-Object { $_ })
            }
        }
        if (-not $list.Count) { return '' }
        if (-not (Test-Path -LiteralPath $BackupFolder)) { New-Item -ItemType Directory -Path $BackupFolder -Force -ErrorAction Stop | Out-Null }
        $file = Join-Path $BackupFolder ('net-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.json')
        ConvertTo-Json -InputObject @($list) -Depth 4 | Set-Content -LiteralPath $file -Encoding UTF8 -ErrorAction Stop
        Write-Log 'Прежние IP и DNS сохранены - вернуть их можно на странице «История и откаты»'
        return $file
    } catch { Write-Log ('Копия настроек сети не сохранилась: ' + $_.Exception.Message) 'warn'; return '' }
}

function Restore-NetSnapshot {
    param([string]$File)
    $netsh = Join-Path $env:WINDIR 'System32\netsh.exe'
    $ok = $true
    try { $saved = Get-Content -LiteralPath $File -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop }
    catch { Write-Log ('Копия настроек сети не прочитана: ' + $_.Exception.Message) 'err'; return $false }
    $adapters = @(Get-NetAdapter -ErrorAction SilentlyContinue)
    foreach ($s in $saved) {
        $a = @($adapters | Where-Object { [string]$_.InterfaceGuid -eq [string]$s.Guid })[0]
        if (-not $a) { Write-Log ('Адаптера «' + $s.Name + '» больше нет - пропускаю') 'warn'; continue }
        $id = [string]$a.ifIndex
        $cur = Get-ItemProperty -LiteralPath ('HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\' + [string]$a.InterfaceGuid) -ErrorAction SilentlyContinue
        $ips = @($s.Ip); $masks = @($s.Mask); $gw = @($s.Gateway)
        $cmds = @()
        # Адрес меняем, только если он отличается: иначе связь зря пропадёт на несколько секунд.
        if (-not $s.Dhcp -and $ips.Count -and $ips.Count -eq $masks.Count) {
            $now = (@($cur.IPAddress | Where-Object { $_ -and $_ -ne '0.0.0.0' } | Select-Object -Unique) -join ',') + '|' + (@($cur.DefaultGateway | Where-Object { $_ -and $_ -ne '0.0.0.0' }) -join ',')
            if ([int]$cur.EnableDHCP -eq 1 -or $now -ne (($ips -join ',') + '|' + ($gw -join ','))) {
                $cmds += 'interface ipv4 set address name=' + $id + ' source=static address=' + $ips[0] + ' mask=' + $masks[0] + ' gateway=' + $(if ($gw.Count) { [string]$gw[0] + ' gwmetric=1' } else { 'none' })
                for ($i = 1; $i -lt $ips.Count; $i++) { $cmds += 'interface ipv4 add address name=' + $id + ' address=' + $ips[$i] + ' mask=' + $masks[$i] }
            }
        } elseif ($s.Dhcp -and $cur -and [int]$cur.EnableDHCP -ne 1) { $cmds += 'interface ipv4 set address name=' + $id + ' source=dhcp' }
        foreach ($c in $cmds) {
            $r = Invoke-ProcessLive -FilePath $netsh -Arguments $c -TimeoutSec 60 -NoCancel -Quiet -Encoding oem
            if ($r.Code -ne 0) { $ok = $false; Write-Log ('«' + $s.Name + '»: адрес не вернулся (netsh, код ' + $r.Code + ')') 'warn' }
        }
        try {
            if (@($s.Dns).Count) { Set-DnsClientServerAddress -InterfaceIndex $a.ifIndex -ServerAddresses @($s.Dns) -ErrorAction Stop }
            elseif (([string]$cur.NameServer).Trim()) { Set-DnsClientServerAddress -InterfaceIndex $a.ifIndex -ResetServerAddresses -ErrorAction Stop }
        } catch { $ok = $false; Write-Log ('«' + $s.Name + '»: DNS не вернулся - ' + $_.Exception.Message) 'warn' }
    }
    Clear-DnsClientCache -ErrorAction SilentlyContinue
    Write-Log $(if ($ok) { 'Прежние настройки сети возвращены' } else { 'Настройки сети возвращены не полностью' }) $(if ($ok) { 'ok' } else { 'warn' })
    Add-History -Kind 'network' -Name 'Откат настроек сети' -Result $(if ($ok) { 'ok' } else { 'fail' })
    return $ok
}

function Restore-HostsBackup {
    param([string]$File)
    try {
        $path = Join-Path $env:WINDIR 'System32\drivers\etc\hosts'
        if (Test-Path -LiteralPath $path) { (Get-Item -LiteralPath $path -Force -ErrorAction Stop).Attributes = 'Normal' }
        [System.IO.File]::WriteAllBytes($path, [System.IO.File]::ReadAllBytes($File))
        Clear-DnsClientCache -ErrorAction SilentlyContinue
        Write-Log 'Прежний файл hosts возвращён' 'ok'
        return $true
    } catch { Write-Log ('Файл hosts не возвращён: ' + $_.Exception.Message) 'warn'; return $false }
}

function Get-BootTimeSec {
    # Время последней загрузки из журнала Diagnostics-Performance (событие 100).
    try {
        $e = Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-Diagnostics-Performance/Operational'; Id = 100 } -MaxEvents 1 -ErrorAction Stop
        $x = [xml]$e.ToXml()
        $bt = ($x.Event.EventData.Data | Where-Object { $_.Name -eq 'BootTime' }).'#text'
        if ($bt) { return [Math]::Round([double]$bt / 1000, 1) }
    } catch {}
    return -1
}

# --- Автозагрузка (используется Главной, страницей «Автозагрузка» и отчётом) ---

function Get-StartupLists {
    # Списки внутри функции: фоновые потоки получают только функции, не переменные.
    return @{
        Heavy = @('steam','discord','onedrive','teams','skype','zoom','epicgames','spotify','adobe creative','creative cloud','ccxprocess','acrotray','origin','eadesktop','battle.net','ubisoft','goggalaxy','dropbox','yandex.disk','yandexdisk','utorrent','bittorrent','opera','browser_assistant','razer synapse','icloud','lghub','overwolf','wallpaper')
        Recommend = @('steam','discord','onedrive','teams','skype','zoom','epicgames','spotify','ccxprocess','adobe gc','adobe arm','acrotray','origin','eadesktop','battle.net','ubisoft','goggalaxy','utorrent','bittorrent','browser_assistant','opera browser assistant','java update','jusched','itunes helper','ituneshelper','quicktime','cortana','microsoft edge update','edgeupdate','yandex','mail.ru','amigo','cisco webex','ccleaner','avast secure browser','wallpaper','overwolf','icloud','dropbox','viber','telegram','whatsapp')
        Never = @('securityhealth','windows defender','windowsdefender','realtek','rthdvcpl','rtkngui','nvidia','nvcontainer','amd','radeon','igfx','intel','synaptics','elan','etd','alps','touchpad','bluetooth','audio','sound','hd audio','waves','dolby','nahimic','asus','lenovo','vantage','hp ','hpq','dell','acer','msi','logitech','kaspersky','eset','avast','avg','norton','mcafee','bitdefender','drweb','dr.web','avira','malwarebytes','sophos','360','comodo','ctfmon','onscreenkeyboard','keyboard','punto','lang')
    }
}

function Resolve-StartupTarget {
    param([string]$Command)
    if ([string]::IsNullOrWhiteSpace($Command)) { return $null }
    $cmd = [Environment]::ExpandEnvironmentVariables($Command.Trim())
    $path = $null
    if ($cmd.StartsWith('"')) {
        $end = $cmd.IndexOf('"', 1)
        if ($end -gt 1) { $path = $cmd.Substring(1, $end - 1) }
    } else {
        $m = [regex]::Match($cmd, '^(.+?\.(exe|com|bat|cmd|lnk))(\s|$)', 'IgnoreCase')
        $path = if ($m.Success) { $m.Groups[1].Value } else { ($cmd -split '\s+')[0] }
    }
    if (-not $path) { return $null }
    if ([System.IO.File]::Exists($path)) { return $path }
    if (-not $path.Contains('\')) {
        foreach ($d in @("$env:WINDIR\System32", $env:WINDIR)) { $c = Join-Path $d $path; if ([System.IO.File]::Exists($c)) { return $c } }
    }
    return $null
}

function Get-StartupApprovedEnabled {
    param([Microsoft.Win32.RegistryKey]$Root, [string]$Sub, [string]$Name)
    try {
        $k = $Root.OpenSubKey('Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\' + $Sub)
        if ($null -eq $k) { return $true }
        try {
            $d = $k.GetValue($Name)
            if ($d -is [byte[]] -and $d.Length -ge 1) { return -not (($d[0] -band 1) -eq 1) }
        } finally { $k.Dispose() }
    } catch {}
    return $true
}

function Get-SavedStartupServices {
    # Службы, которые выключил PotatoPC: имя -> был ли отложенный запуск. Без этого списка
    # выключенная служба («Вручную») пропала бы со страницы и её нельзя было бы включить обратно.
    $h = @{}
    try {
        $o = Get-Content -LiteralPath (Join-Path $BackupFolder 'startup-services.json') -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
        foreach ($p in $o.PSObject.Properties) { $h[$p.Name] = [bool]$p.Value }
    } catch {}
    return $h
}

function Set-SavedStartupService {
    param([string]$Name, [bool]$Off, [bool]$Delayed = $false)
    $h = Get-SavedStartupServices
    if ($Off) { $h[$Name] = $Delayed } else { $h.Remove($Name) }
    if (-not (Test-Path -LiteralPath $BackupFolder)) { New-Item -ItemType Directory -Path $BackupFolder -Force -ErrorAction Stop | Out-Null }
    ConvertTo-Json -InputObject $h | Set-Content -LiteralPath (Join-Path $BackupFolder 'startup-services.json') -Encoding UTF8 -ErrorAction Stop
}

function Get-StartupItems {
    # Возвращает список элементов автозагрузки. -WithIcons: PNG-байты значков.
    param([switch]$WithIcons, [switch]$IncludeServices)
    $items = New-Object System.Collections.ArrayList
    $hkcu = [Microsoft.Win32.Registry]::CurrentUser
    $hklm = [Microsoft.Win32.Registry]::LocalMachine
    $sources = @(
        @{ Root = $hkcu; Hive = 'HKCU'; Key = 'Software\Microsoft\Windows\CurrentVersion\Run'; Approved = 'Run'; Label = 'Реестр (пользователь)' },
        @{ Root = $hklm; Hive = 'HKLM'; Key = 'Software\Microsoft\Windows\CurrentVersion\Run'; Approved = 'Run'; Label = 'Реестр (все пользователи)' },
        @{ Root = $hklm; Hive = 'HKLM'; Key = 'Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run'; Approved = 'Run32'; Label = 'Реестр (все, 32-бит)' }
    )
    foreach ($src in $sources) {
        $k = $null
        try {
            $k = $src.Root.OpenSubKey($src.Key)
            if ($null -eq $k) { continue }
            foreach ($n in $k.GetValueNames()) {
                if ([string]::IsNullOrEmpty($n)) { continue }
                $cmd = [string]$k.GetValue($n)
                [void]$items.Add(@{
                    Kind = 'reg'; Name = $n; RegName = $n; Command = $cmd; Source = $src.Label; Hive = $src.Hive; Key = $src.Key; Approved = $src.Approved
                    Enabled = (Get-StartupApprovedEnabled -Root $src.Root -Sub $src.Approved -Name $n)
                })
            }
        } catch {} finally { if ($k) { $k.Dispose() } }
    }
    foreach ($f in @(@{ Dir = [Environment]::GetFolderPath('Startup'); Root = $hkcu; Label = 'Папка «Автозагрузка»' },
                     @{ Dir = [Environment]::GetFolderPath('CommonStartup'); Root = $hklm; Label = 'Папка «Автозагрузка» (все)' })) {
        if (-not $f.Dir -or -not (Test-Path -LiteralPath $f.Dir)) { continue }
        foreach ($file in @(Get-ChildItem -LiteralPath $f.Dir -File -Force -ErrorAction SilentlyContinue)) {
            if ($file.Name -ieq 'desktop.ini') { continue }
            $disabledByName = $file.Name.EndsWith('.disabled', [StringComparison]::OrdinalIgnoreCase)
            $orig = if ($disabledByName) { $file.Name.Substring(0, $file.Name.Length - 9) } else { $file.Name }
            $target = $file.FullName
            if ($orig -like '*.lnk') {
                try { $sh = New-Object -ComObject WScript.Shell; $t = $sh.CreateShortcut($file.FullName).TargetPath; if ($t) { $target = $t } } catch {}
            }
            [void]$items.Add(@{
                Kind = 'folder'; Name = [System.IO.Path]::GetFileNameWithoutExtension($orig); Command = $target; File = $file.FullName
                FileName = $orig; Source = $f.Label; Hive = $(if ($f.Root -eq $hklm) { 'HKLM' } else { 'HKCU' })
                Enabled = (-not $disabledByName) -and (Get-StartupApprovedEnabled -Root $f.Root -Sub 'StartupFolder' -Name $orig)
            })
        }
    }
    try {
        foreach ($t in @(Get-ScheduledTask -ErrorAction Stop | Where-Object { $_.TaskPath -notlike '\Microsoft\*' })) {
            $trig = @($t.Triggers | ForEach-Object { $_.CimClass.CimClassName })
            if (-not ($trig -match 'Logon|Boot')) { continue }
            $exe = ''
            try { $exe = [string]@($t.Actions)[0].Execute } catch {}
            [void]$items.Add(@{
                Kind = 'task'; Name = $t.TaskName; Command = $exe; TaskPath = $t.TaskPath; Source = 'Планировщик задач'
                Enabled = ($t.State -ne 'Disabled')
            })
        }
    } catch {}
    if ($IncludeServices) {
        try {
            $saved = Get-SavedStartupServices
            foreach ($svc in @(Get-CimInstance Win32_Service -ErrorAction Stop | Where-Object { $_.StartMode -eq 'Auto' -or $saved.ContainsKey([string]$_.Name) })) {
                $p = [string]$svc.PathName
                if ($p -match '(?i)\\windows\\(system32|syswow64)\\' -or $p -match '(?i)\\windows\\') { continue }
                if ($p -match '(?i)\\Microsoft\\|Windows Defender|\\Program Files\\Windows ') { continue }
                [void]$items.Add(@{ Kind = 'service'; Name = [string]$svc.DisplayName; ServiceName = [string]$svc.Name; Command = $p; Source = 'Служба'; Enabled = ($svc.StartMode -eq 'Auto') })
            }
        } catch {}
    }
    $L = Get-StartupLists
    foreach ($it in $items) {
        $path = Resolve-StartupTarget -Command $it.Command
        $it.Target = $path
        $pub = ''
        if ($path) { try { $vi = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($path); $pub = [string]$vi.CompanyName; if ($vi.FileDescription -and $it.Kind -eq 'reg' -and $it.Name -match '^[\{\w-]{20,}') { $it.Name = [string]$vi.FileDescription } } catch {} }
        $it.Publisher = $pub
        # Без папки пользователя: иначе имя вроде «Dell» в пути совпадёт со списком производителей.
        $cmd = [string]$it.Command
        if ($env:USERPROFILE) { $cmd = $cmd -replace [regex]::Escape($env:USERPROFILE), '' }
        $hay = (($it.Name + ' ' + $cmd + ' ' + $pub).ToLowerInvariant())
        $never = $false; foreach ($w in $L.Never) { if ($hay.Contains($w)) { $never = $true; break } }
        $rec = $false; if (-not $never) { foreach ($w in $L.Recommend) { if ($hay.Contains($w)) { $rec = $true; break } } }
        $heavy = $false; foreach ($w in $L.Heavy) { if ($hay.Contains($w)) { $heavy = $true; break } }
        $impact = 1
        if ($heavy) { $impact = 3 } elseif ($it.Kind -eq 'reg' -or $it.Kind -eq 'folder') {
            $size = 0; try { if ($path) { $size = (Get-Item -LiteralPath $path -ErrorAction Stop).Length } } catch {}
            $impact = if ($size -gt 20MB) { 2 } else { 1 }
        } elseif ($it.Kind -eq 'service') { $impact = 2 }
        $it.Never = $never; $it.Recommend = $rec; $it.Impact = $impact
        $it.Id = ($it.Kind + '|' + $it.Hive + '|' + $it.Key + '|' + $it.TaskPath + '|' + $it.Name + '|' + $it.File + '|' + $it.ServiceName)
        $it.Icon = $null
        if ($WithIcons -and $path) { $it.Icon = ConvertTo-IconPng -Path $path }
    }
    return @($items)
}

function ConvertTo-IconPng {
    # Значок файла (exe, dll, ico, png) -> PNG-байты для New-AppIcon. $null, если не вышло.
    param([string]$Path)
    if (-not $Path) { return $null }
    $Path = ([Environment]::ExpandEnvironmentVariables($Path)).Trim('"', ' ')
    try { if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $null } } catch { return $null }
    try {
        Add-Type -AssemblyName System.Drawing -ErrorAction SilentlyContinue
        $ext = [System.IO.Path]::GetExtension($Path).ToLowerInvariant()
        if ($ext -eq '.png') { return , ([System.IO.File]::ReadAllBytes($Path)) }
        $ico = if ($ext -eq '.ico') { New-Object System.Drawing.Icon ($Path, 48, 48) } else { [System.Drawing.Icon]::ExtractAssociatedIcon($Path) }
        if (-not $ico) { return $null }
        $bmp = $ico.ToBitmap(); $ms = New-Object System.IO.MemoryStream
        $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
        $out = $ms.ToArray(); $ms.Dispose(); $bmp.Dispose(); $ico.Dispose()
        return , $out
    } catch { return $null }
}

function Get-ShellIconPng {
    # Значок из ресурсов системного файла (как в Проводнике): Index >= 0 - по порядку,
    # отрицательный - по номеру ресурса. PNG-байты или $null.
    param([string]$File, [int]$Index = 0, [int]$Size = 48)
    try {
        Add-Type -AssemblyName System.Drawing -ErrorAction SilentlyContinue
        if (-not ('PotatoPC.ShellIcon' -as [type])) {
            Add-Type -Namespace PotatoPC -Name ShellIcon -MemberDefinition @'
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern uint PrivateExtractIcons(string file, int index, int cx, int cy, IntPtr[] icons, uint[] ids, uint n, uint flags);
[DllImport("user32.dll")] public static extern bool DestroyIcon(IntPtr h);
'@
        }
        $h = New-Object IntPtr[] 1; $id = New-Object UInt32[] 1
        $n = [PotatoPC.ShellIcon]::PrivateExtractIcons($File, $Index, $Size, $Size, $h, $id, 1, 0)
        if ($n -lt 1 -or $h[0] -eq [IntPtr]::Zero) { return $null }
        try {
            $ico = [System.Drawing.Icon]::FromHandle($h[0])
            $bmp = $ico.ToBitmap(); $ms = New-Object System.IO.MemoryStream
            $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
            $out = $ms.ToArray(); $ms.Dispose(); $bmp.Dispose()
            return , $out
        } finally { [void][PotatoPC.ShellIcon]::DestroyIcon($h[0]) }
    } catch { return $null }
}

function Get-MsiProductIcon {
    # Значок MSI-программы: HKCR\Installer\Products\<упакованный GUID>\ProductIcon.
    param([string]$Guid)
    $g = $Guid.Trim('{}').Replace('-', '')
    if ($g.Length -ne 32) { return '' }
    $p = ''
    foreach ($seg in @($g.Substring(0, 8), $g.Substring(8, 4), $g.Substring(12, 4))) { $a = $seg.ToCharArray(); [array]::Reverse($a); $p += -join $a }
    for ($i = 16; $i -lt 32; $i += 2) { $p += [string]$g[$i + 1] + [string]$g[$i] }
    # Напрямую через .NET и HKLM: HKCR через провайдер PowerShell - ~0,3 с на каждый запрос.
    try {
        $k = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SOFTWARE\Classes\Installer\Products\' + $p)
        if (-not $k) { return '' }
        $v = [string]$k.GetValue('ProductIcon'); $k.Close()
        return $v
    } catch { return '' }
}

function Find-ProgramIconPath {
    # Где взять значок программы из «Удаления программ», если DisplayIcon нет или он битый:
    # значок MSI, главный exe в папке установки, деинсталлятор.
    param([string]$DisplayIcon, [string]$Msi, [string]$Location, [string]$Exe, [string]$Name)
    $c = ([Environment]::ExpandEnvironmentVariables(([string]$DisplayIcon -replace ',\s*-?\d+$', ''))).Trim('"', ' ')
    if ($c -and (Test-Path -LiteralPath $c -PathType Leaf -ErrorAction SilentlyContinue)) { return $c }
    if ($Msi) { $c = Get-MsiProductIcon -Guid $Msi; if ($c -and (Test-Path -LiteralPath $c -PathType Leaf -ErrorAction SilentlyContinue)) { return $c } }
    if ($Location -and (Test-Path -LiteralPath $Location -PathType Container -ErrorAction SilentlyContinue)) {
        $exes = @(Get-ChildItem -LiteralPath $Location -Filter '*.exe' -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -notmatch '(?i)^(unins|uninst|setup|install|update|crash|helper|elevat|notif|vc_?redist)' })
        if ($exes.Count) {
            $words = @(([string]$Name).ToLowerInvariant() -split '[^a-zа-я0-9]+' | Where-Object { $_.Length -ge 3 })
            $hit = @($exes | Where-Object { $bn = $_.BaseName.ToLowerInvariant(); @($words | Where-Object { $bn.Contains($_) -or $_.Contains($bn) }).Count })
            if ($hit.Count) { return ($hit | Sort-Object Length -Descending | Select-Object -First 1).FullName }
            return ($exes | Sort-Object Length -Descending | Select-Object -First 1).FullName
        }
    }
    if ($Exe -and $Exe -notmatch '(?i)\\(msiexec|rundll32|cmd|powershell)\.exe$' -and (Test-Path -LiteralPath $Exe -PathType Leaf -ErrorAction SilentlyContinue)) { return $Exe }
    return ''
}

function Get-StoreAppIconPng {
    # Значок приложения из Microsoft Store: Logo из манифеста (файлы лежат с суффиксами scale-100 и т.п.).
    param([string]$InstallLocation, [string]$Logo)
    if (-not $InstallLocation -or -not $Logo) { return $null }
    try {
        $dir = Join-Path $InstallLocation (Split-Path $Logo -Parent)
        $base = [System.IO.Path]::GetFileNameWithoutExtension($Logo)
        $ext = [System.IO.Path]::GetExtension($Logo)
        $f = @(Get-ChildItem -LiteralPath $dir -Filter ($base + '*' + $ext) -File -ErrorAction Stop)
        if (-not $f.Count) { return $null }
        $pick = @($f | Where-Object { $_.Name -match '(?i)scale-200|targetsize-48' })[0]
        if (-not $pick) { $pick = @($f | Where-Object { $_.Name -match '(?i)scale-100' })[0] }
        if (-not $pick) { $pick = $f[0] }
        return , ([System.IO.File]::ReadAllBytes($pick.FullName))
    } catch { return $null }
}

function Set-StartupItemEnabled {
    # Включает/выключает элемент автозагрузки так же, как это делает Диспетчер задач.
    param($Item, [bool]$Enable)
    switch ($Item.Kind) {
        'reg' {
            $root = if ($Item.Hive -eq 'HKCU') { [Microsoft.Win32.Registry]::CurrentUser } else { [Microsoft.Win32.Registry]::LocalMachine }
            $sub = 'Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\' + $Item.Approved
            $k = $root.CreateSubKey($sub)
            try {
                $data = [byte[]](0x02,0,0,0,0,0,0,0,0,0,0,0)
                if (-not $Enable) { $data[0] = 0x03; $ft = [BitConverter]::GetBytes((Get-Date).ToFileTime()); [Array]::Copy($ft, 0, $data, 4, 8) }
                # RegName - имя в реестре: на странице вместо него может стоять понятное название.
                $k.SetValue($(if ($Item.RegName) { $Item.RegName } else { $Item.Name }), $data, [Microsoft.Win32.RegistryValueKind]::Binary)
            } finally { $k.Dispose() }
        }
        'folder' {
            $root = if ($Item.Hive -eq 'HKCU') { [Microsoft.Win32.Registry]::CurrentUser } else { [Microsoft.Win32.Registry]::LocalMachine }
            # Возвращаем старый способ (.disabled), если элемент был так выключен.
            if ($Enable -and $Item.File -like '*.disabled') {
                Rename-Item -LiteralPath $Item.File -NewName $Item.FileName -Force -ErrorAction Stop
                # Файл теперь под настоящим именем: иначе следующее включение снова искало бы .disabled.
                $Item.File = Join-Path (Split-Path -Parent $Item.File) $Item.FileName
            }
            $k = $root.CreateSubKey('Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder')
            try {
                $data = [byte[]](0x02,0,0,0,0,0,0,0,0,0,0,0)
                if (-not $Enable) { $data[0] = 0x03; $ft = [BitConverter]::GetBytes((Get-Date).ToFileTime()); [Array]::Copy($ft, 0, $data, 4, 8) }
                $k.SetValue($Item.FileName, $data, [Microsoft.Win32.RegistryValueKind]::Binary)
            } finally { $k.Dispose() }
        }
        'task' {
            if ($Enable) { Enable-ScheduledTask -TaskName $Item.Name -TaskPath $Item.TaskPath -ErrorAction Stop | Out-Null }
            else { Disable-ScheduledTask -TaskName $Item.Name -TaskPath $Item.TaskPath -ErrorAction Stop | Out-Null }
        }
        'service' {
            # Службы не выключаем совсем: «Вручную» - запустятся, когда понадобятся.
            $sn = [string]$Item.ServiceName
            if ($Enable) {
                $delayed = [bool](Get-SavedStartupServices)[$sn]
                Set-Service -Name $sn -StartupType Automatic -ErrorAction Stop
                if ($delayed) { & (Join-Path $env:WINDIR 'System32\sc.exe') config $sn start= delayed-auto | Out-Null }
                Set-SavedStartupService -Name $sn -Off $false
            } else {
                $delayed = Test-Reg ('HKLM:\SYSTEM\CurrentControlSet\Services\' + $sn) 'DelayedAutostart' 1
                # Сначала запоминаем: иначе при сбое записи служба пропала бы из списка.
                Set-SavedStartupService -Name $sn -Off $true -Delayed $delayed
                Set-Service -Name $sn -StartupType Manual -ErrorAction Stop
            }
        }
    }
    Add-History -Kind 'startup' -Name ($(if ($Enable) { 'Включено в автозагрузке: ' } else { 'Выключено из автозагрузки: ' }) + $Item.Name)
}

# --- Проверки и оценка ---

function Get-QuickJunkBytes {
    # Быстрая оценка мусора: Temp, кэш обновлений, отчёты об ошибках. Не дольше ~6 с.
    $sum = 0L
    $deadline = (Get-Date).AddSeconds(6)
    foreach ($d in @($env:TEMP, (Join-Path $env:WINDIR 'Temp'), (Join-Path $env:WINDIR 'SoftwareDistribution\Download'), (Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\WER'), (Join-Path $env:ProgramData 'Microsoft\Windows\WER'), (Join-Path $env:LOCALAPPDATA 'CrashDumps'))) {
        if (-not $d -or -not [System.IO.Directory]::Exists($d)) { continue }
        try {
            $stack = New-Object System.Collections.Stack; $stack.Push($d)
            while ($stack.Count -gt 0 -and (Get-Date) -lt $deadline) {
                $di = New-Object System.IO.DirectoryInfo -ArgumentList ([string]$stack.Pop())
                try {
                    foreach ($e in $di.EnumerateFileSystemInfos()) {
                        if (($e.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) { continue }
                        if ($e -is [System.IO.DirectoryInfo]) { $stack.Push($e.FullName) } else { $sum += $e.Length }
                    }
                } catch {}
            }
        } catch {}
    }
    return $sum
}

function Get-CpuPlanMax {
    # «Максимальное состояние процессора» в текущем плане питания: @{ Ac; Dc } в процентах.
    # Вывод powercfg переведён на язык системы, поэтому берём только hex-числа: последние два - от сети и от батареи.
    $r = @{ Ac = 100; Dc = 100 }
    try {
        $hex = @([regex]::Matches(((powercfg /q SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMAX 2>$null) -join "`n"), '0x([0-9a-fA-F]{8})') | ForEach-Object { [Convert]::ToInt32($_.Groups[1].Value, 16) })
        if ($hex.Count -ge 2) { $r.Ac = $hex[$hex.Count - 2]; $r.Dc = $hex[$hex.Count - 1] }
    } catch {}
    return $r
}

function Set-CpuPlanMax100 {
    # Возвращает 100% максимальной скорости процессора в текущем плане питания (от сети и от батареи).
    powercfg /setacvalueindex SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMAX 100 2>$null | Out-Null
    powercfg /setdcvalueindex SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMAX 100 2>$null | Out-Null
    powercfg /setactive SCHEME_CURRENT 2>$null | Out-Null
}

function Get-BatteryHealth {
    # Износ батареи: сколько ёмкости осталось от новой. $null - батареи нет.
    $b = $null
    try { $b = @(Get-CimInstance Win32_Battery -ErrorAction Stop) | Select-Object -First 1 } catch {}
    if (-not $b) { return $null }
    # BatteryStatus 2 = питание от сети; 1 = разряжается.
    $r = @{ Charge = [int]$b.EstimatedChargeRemaining; OnAc = ([int]$b.BatteryStatus -ne 1); Design = 0.0; Full = 0.0; Cycles = 0; HealthPct = -1 }
    try {
        $r.Design = [double](@(Get-CimInstance -Namespace root\wmi -ClassName BatteryStaticData -ErrorAction Stop)[0].DesignedCapacity)
        $r.Full = [double](@(Get-CimInstance -Namespace root\wmi -ClassName BatteryFullChargedCapacity -ErrorAction Stop)[0].FullChargedCapacity)
        try { $r.Cycles = [int](@(Get-CimInstance -Namespace root\wmi -ClassName BatteryCycleCount -ErrorAction Stop)[0].CycleCount) } catch {}
    } catch {}
    if ($r.Design -le 0 -or $r.Full -le 0) {
        # Запасной путь: отчёт о батарее Windows в XML.
        $x = Join-Path $env:TEMP ('potato-battery-' + [guid]::NewGuid().ToString('N') + '.xml')
        try {
            powercfg /batteryreport /xml /output $x 2>$null | Out-Null
            if (Test-Path -LiteralPath $x) {
                [xml]$doc = Get-Content -LiteralPath $x -Raw -Encoding UTF8
                $bat = @($doc.BatteryReport.Batteries.Battery)[0]
                if ($bat) { $r.Design = [double]$bat.DesignCapacity; $r.Full = [double]$bat.FullChargeCapacity; $r.Cycles = [int]$bat.CycleCount }
            }
        } catch {} finally { Remove-Item -LiteralPath $x -Force -ErrorAction SilentlyContinue }
    }
    if ($r.Design -gt 0 -and $r.Full -gt 0) { $r.HealthPct = [int][Math]::Min(100, [Math]::Round(100 * $r.Full / $r.Design)) }
    return $r
}

function Get-CpuThrottle {
    # Замер скорости процессора под короткой нагрузкой (~2 с на одном ядре).
    # Простой процессор сам сбрасывает частоту - это нормально, поэтому без нагрузки мерить бессмысленно.
    $r = @{ Ok = $false; NominalMHz = 0; LoadMHz = 0; Pct = 0; LimitPct = 100; Plan = (Get-CpuPlanMax); OnAc = $true }
    $ps = $null
    try {
        $ps = [powershell]::Create()
        [void]$ps.AddScript('$e = [DateTime]::Now.AddMilliseconds(1800); $x = 0; while ([DateTime]::Now -lt $e) { $x++ }')
        $h = $ps.BeginInvoke()
        Start-Sleep -Milliseconds 600
        [void](Get-CimInstance Win32_PerfFormattedData_Counters_ProcessorInformation -ErrorAction Stop)
        Start-Sleep -Milliseconds 700
        $cores = @(Get-CimInstance Win32_PerfFormattedData_Counters_ProcessorInformation -ErrorAction Stop | Where-Object { $_.Name -notlike '*_Total' })
        [void]$ps.EndInvoke($h)
        if ($cores.Count -gt 0) {
            # ProcessorFrequency - номинальная частота; реальная = номинальная × % производительности.
            $r.NominalMHz = [int](($cores | Measure-Object ProcessorFrequency -Maximum).Maximum)
            $r.Pct = [int](($cores | Measure-Object PercentProcessorPerformance -Maximum).Maximum)
            $r.LimitPct = [int](($cores | Measure-Object PercentPerformanceLimit -Minimum).Minimum)
            $r.LoadMHz = [int]($r.NominalMHz * $r.Pct / 100)
            $r.Ok = ($r.NominalMHz -gt 0 -and $r.Pct -gt 0)
        }
    } catch {} finally { if ($ps) { $ps.Dispose() } }
    try { $b = @(Get-CimInstance Win32_Battery -ErrorAction Stop) | Select-Object -First 1; if ($b) { $r.OnAc = ([int]$b.BatteryStatus -ne 1) } } catch {}
    return $r
}

function Format-GHz($MHz) { return ('{0:0.00} ГГц' -f ($MHz / 1000.0)) }

function Get-HealthChecks {
    param($Summary, $StartupItems = $null)
    $c = New-Object System.Collections.ArrayList
    function Add-Check($Area, $Level, $Title, $Detail, $Fix, $Weight = 10) {
        [void]$c.Add(@{ Area = $Area; Level = $Level; Title = $Title; Detail = $Detail; Fix = $Fix; Weight = $Weight })
    }
    # Безопасность
    try {
        $off = @(Get-NetFirewallProfile -ErrorAction Stop | Where-Object { -not $_.Enabled })
        if ($off.Count -eq 0) { Add-Check 'security' 'ok' 'Брандмауэр включён' 'Все сети' '' 25 }
        else { Add-Check 'security' 'bad' 'Брандмауэр выключен' (($off | ForEach-Object { $_.Name }) -join ', ') 'protect' 25 }
    } catch {}
    $av = Get-AntivirusState
    if ($av.Ok) { Add-Check 'security' 'ok' ($av.Title) ($av.Detail) '' 30 }
    else { Add-Check 'security' 'bad' ($av.Title) ($av.Detail) 'protect' 30 }
    try {
        if (-not (Test-UacOn)) { Add-Check 'security' 'bad' 'Контроль учётных записей (UAC) выключен' 'Любая программа получает права администратора молча' 'tweaks:08' 20 }
    } catch {}
    if (-not (Test-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'NoDriveTypeAutoRun' 255)) {
        Add-Check 'security' 'warn' 'Автозапуск с флешек включён' 'Так распространяются вирусы с USB' 'tweaks:08' 10
    }
    try {
        if ((Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server' -Name fDenyTSConnections -ErrorAction Stop).fDenyTSConnections -eq 0) {
            Add-Check 'security' 'warn' 'Удалённый рабочий стол открыт' 'Если вы им не пользуетесь - закройте' 'protect' 10
        }
    } catch {}
    # Приватность
    $tel = $null
    try { $tel = [int](Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' -Name AllowTelemetry -ErrorAction Stop).AllowTelemetry } catch {}
    if ($null -eq $tel -or $tel -ge 2) { Add-Check 'privacy' 'warn' 'Телеметрия на полном уровне' 'Твик «Диагностические данные на минимум»' 'tweaks:03' 40 }
    else { Add-Check 'privacy' 'ok' 'Телеметрия на минимуме' '' '' 40 }
    if (-not (Test-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'SystemPaneSuggestionsEnabled' 0)) {
        Add-Check 'privacy' 'warn' 'Реклама и «рекомендации» Windows включены' 'Твик «Без рекламы Windows»' 'tweaks:01' 30
    }
    if (-not (Test-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'PublishUserActivities' 0)) {
        Add-Check 'privacy' 'warn' 'История действий собирается' 'Твик «Выкл. историю действий»' 'tweaks:03' 30
    }
    # Скорость
    if ($null -eq $StartupItems) { $StartupItems = Get-StartupItems }
    $en = @($StartupItems | Where-Object { $_.Enabled })
    $recEn = @($en | Where-Object { $_.Recommend })
    if ($recEn.Count -ge 3 -or $en.Count -gt 15) { Add-Check 'speed' 'warn' ($en.Count.ToString() + ' программ в автозагрузке') ('Лишних: ' + $recEn.Count + '. Отключите - вход станет быстрее') 'startup' 35 }
    else { Add-Check 'speed' 'ok' ('Автозагрузка в порядке (' + $en.Count + ')') '' '' 35 }
    if ($Summary.RamTotal -gt 0) {
        $used = 1 - ($Summary.RamFree / $Summary.RamTotal)
        if ($used -gt 0.85) { Add-Check 'speed' 'bad' ('Память занята на ' + [int]($used * 100) + '%') 'Закройте лишние программы или отключите фоновые' 'startup' 25 }
    }
    if (-not (Test-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects' 'VisualFXSetting' 2) -and ($Summary.RamTotal -le 8GB -or $Summary.Disk.Media -eq 'HDD')) {
        Add-Check 'speed' 'warn' 'Включены визуальные эффекты' 'На слабом ПК их лучше выключить' 'tweaks:01' 20
    }
    if ($Summary.Uptime -gt 5 * 86400) { Add-Check 'speed' 'warn' ('Без перезагрузки ' + (Format-Duration $Summary.Uptime)) 'Перезагрузка освободит память' '' 10 }
    if (Test-PendingReboot) { Add-Check 'speed' 'warn' 'Ожидается перезагрузка' 'Windows ждёт перезагрузки, чтобы закончить обновление' '' 10 }
    # Процессор и батарея: что не даёт процессору работать на полной скорости.
    $bat = Get-BatteryHealth
    $cpu = Get-CpuThrottle
    if ($cpu.Ok) {
        $planMax = if ($cpu.OnAc) { $cpu.Plan.Ac } else { $cpu.Plan.Dc }
        $speed = (Format-GHz $cpu.LoadMHz) + ' из ' + (Format-GHz $cpu.NominalMHz)
        if ($cpu.Pct -lt 60) {
            if ($planMax -lt 100 -and $cpu.Pct -le $planMax + 15) {
                Add-Check 'speed' 'bad' ('Процессор зажат: ' + $speed) ('Ограничивает план питания Windows (максимум ' + $planMax + '%)') 'cpumax' 30
            } else {
                $why = if ($bat -and $bat.HealthPct -ge 0 -and $bat.HealthPct -lt 40) { 'скорее всего из-за изношенной батареи' }
                       elseif ($Summary.IsLaptop -and -not $bat) { 'батарея не определяется - без неё ноутбук держит процессор на минимуме' }
                       elseif ($Summary.IsLaptop) { 'из-за батареи, неподходящей зарядки или перегрева' }
                       else { 'из-за перегрева или слабого блока питания' }
                Add-Check 'speed' 'bad' ('Процессор зажат: ' + $speed) ('Ограничивает ' + $(if ($Summary.IsLaptop) { 'сам ноутбук (BIOS)' } else { 'материнская плата (BIOS)' }) + ', не Windows: ' + $why) '' 30
            }
        } elseif ($planMax -lt 100) {
            Add-Check 'speed' 'warn' ('План питания ограничивает процессор до ' + $planMax + '%') 'Процессор не может разогнаться до полной скорости' 'cpumax' 20
        } else {
            Add-Check 'speed' 'ok' ('Процессор на полной скорости: ' + (Format-GHz $cpu.LoadMHz)) '' '' 30
        }
    }
    if ($bat -and $bat.HealthPct -ge 0) {
        $det = 'Держит ' + [int]($bat.Full / 1000) + ' из ' + [int]($bat.Design / 1000) + ' Вт·ч' + $(if ($bat.Cycles -gt 0) { ', циклов: ' + $bat.Cycles } else { '' })
        if ($bat.HealthPct -lt 40) { Add-Check 'speed' 'bad' ('Батарея изношена: осталось ' + $bat.HealthPct + '% ёмкости') ($det + '. Пора заменить') '' 10 }
        elseif ($bat.HealthPct -lt 70) { Add-Check 'speed' 'warn' ('Батарея устала: осталось ' + $bat.HealthPct + '% ёмкости') $det '' 10 }
        else { Add-Check 'speed' 'ok' ('Батарея в порядке: ' + $bat.HealthPct + '% ёмкости') $det '' 10 }
    }
    # Чистота
    $junk = Get-QuickJunkBytes
    $level = if ($junk -gt 3GB) { 'bad' } elseif ($junk -gt 500MB) { 'warn' } else { 'ok' }
    Add-Check 'clean' $level ('Мусор: ' + (Format-Size $junk)) 'Temp, кэш обновлений, отчёты об ошибках' $(if ($level -ne 'ok') { 'clean' } else { '' }) 50
    if ($Summary.Disk.Total -gt 0) {
        $freePct = $Summary.Disk.Free / $Summary.Disk.Total
        if ($freePct -lt 0.10) { Add-Check 'clean' 'bad' ('Мало места на ' + $env:SystemDrive + ' ' + (Format-Size $Summary.Disk.Free)) 'Меньше 10% - Windows начинает тормозить' 'clean' 50 }
        elseif ($freePct -lt 0.2) { Add-Check 'clean' 'warn' ('Свободно ' + [int]($freePct * 100) + '% на ' + $env:SystemDrive) '' 'clean' 30 }
    }
    return @($c)
}

function Get-HealthScore {
    param($Checks)
    $areas = @{}
    foreach ($a in @('speed','clean','privacy','security')) {
        $list = @($Checks | Where-Object { $_.Area -eq $a })
        if ($list.Count -eq 0) { $areas[$a] = 100; continue }
        $total = 0.0; $got = 0.0
        foreach ($x in $list) {
            $total += $x.Weight
            $got += switch ($x.Level) { 'ok' { $x.Weight } 'warn' { $x.Weight * 0.45 } default { 0 } }
        }
        # Проверки «только при проблеме» (без ok-записи) должны снижать, а не задавать оценку целиком.
        $areas[$a] = [int][Math]::Round(100 * $got / [Math]::Max(1, $total))
    }
    $areas.total = [int][Math]::Round(($areas.speed * 0.3) + ($areas.clean * 0.2) + ($areas.privacy * 0.15) + ($areas.security * 0.35))
    return $areas
}

function Get-AntivirusState {
    $r = @{ Ok = $false; Title = 'Антивирус не найден'; Detail = 'Включите Защитник Windows'; Defender = $false; Products = @() }
    try {
        $r.Products = @(Get-CimInstance -Namespace root\SecurityCenter2 -ClassName AntiVirusProduct -ErrorAction Stop | ForEach-Object {
            # productState: бит 0x1000 = включён, 0x10 = базы устарели.
            $st = [int]$_.productState
            @{ Name = [string]$_.displayName; On = (($st -band 0x1000) -ne 0); Outdated = (($st -band 0x10) -ne 0) }
        })
    } catch {}
    try {
        $mp = Get-MpComputerStatus -ErrorAction Stop
        if ($mp.AntivirusEnabled -and $mp.RealTimeProtectionEnabled) {
            $r.Defender = $true
            $age = [int]$mp.AntivirusSignatureAge
            $r.Ok = ($age -le 7)
            $r.Title = if ($r.Ok) { 'Защитник Windows активен' } else { 'Базы Защитника устарели' }
            $r.Detail = 'Базы от ' + ([datetime]$mp.AntivirusSignatureLastUpdated).ToString('dd.MM')
            return $r
        }
    } catch {}
    $on = @($r.Products | Where-Object { $_.On -and $_.Name -notmatch '(?i)defender' })
    if ($on.Count -gt 0) {
        $r.Ok = -not $on[0].Outdated
        $r.Title = $on[0].Name + $(if ($r.Ok) { ' активен' } else { ': базы устарели' })
        $r.Detail = 'Сторонний антивирус'
    } else {
        $r.Title = 'Защита в реальном времени выключена'
    }
    return $r
}

function Test-PendingReboot {
    if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') { return $true }
    if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') { return $true }
    return $false
}

function Get-RecommendedPreset {
    param($Summary)
    if ($Summary.RamTotal -le 4.5GB -or $Summary.Disk.Media -eq 'HDD' -or $Summary.Cores -le 2) { return 'potato' }
    if (@($Summary.Gpus | Where-Object { $_.Discrete }).Count -gt 0 -and $Summary.RamTotal -ge 7.5GB) { return 'game' }
    return 'office'
}
