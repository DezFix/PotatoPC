# PotatoPC v7 - открытые программы: кто мешает и как вежливо попросить закрыться.
# Силой ничего не завершаем: программа вправе отказаться, если есть несохранённое.

function Initialize-PotatoLock {
    if ('PotatoLock' -as [type]) { return $true }
    try { Add-Type -TypeDefinition ([System.IO.File]::ReadAllText((Join-Path $AssetsFolder 'PotatoLock.cs'), [System.Text.Encoding]::UTF8)) -ErrorAction Stop; return $true }
    catch { Write-Log ('Модуль закрытия программ не загрузился: ' + $_.Exception.Message) 'err'; return $false }
}

function Get-OwnProcessIds {
    # Мы сами и те, кто нас запустил (например, Терминал): их закрывать нельзя.
    $ids = @($PID)
    $cur = [int]$PID
    for ($i = 0; $i -lt 12; $i++) {
        $p = $null
        try { $p = Get-CimInstance Win32_Process -Filter ('ProcessId=' + $cur) -ErrorAction Stop } catch {}
        if (-not $p -or [int]$p.ParentProcessId -le 4 -or $ids -contains [int]$p.ParentProcessId) { break }
        $cur = [int]$p.ParentProcessId
        $ids += $cur
    }
    return $ids
}

function Get-RunningByName {
    # Процессы с такими именами (без .exe) в нашем сеансе. Не удалось узнать - исключение.
    param([string[]]$Names)
    if (-not @($Names).Count) { return @() }
    $sid = [System.Diagnostics.Process]::GetCurrentProcess().SessionId
    return @([System.Diagnostics.Process]::GetProcesses() | Where-Object { $Names -contains $_.ProcessName -and $_.SessionId -eq $sid })
}

function Test-ProgramFolder {
    # Папка принадлежит одной программе? Общие папки (Program Files, Windows, AppData) не подходят:
    # иначе «закрыть программу» закрыло бы всё подряд.
    param([string]$Path)
    if (-not $Path -or $Path -notmatch '^[A-Za-z]:\\[^\\]') { return $false }
    $p = $Path.TrimEnd('\')
    $win = $env:WINDIR.TrimEnd('\')
    if ($p -ieq $win -or $p.StartsWith($win + '\', [StringComparison]::OrdinalIgnoreCase)) { return $false }
    if ($p -match '(?i)\\(Common Files|Package Cache|Temp|WindowsApps)(\\|$)') { return $false }
    foreach ($x in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:ProgramW6432, $env:ProgramData, $env:PUBLIC, $env:USERPROFILE, $env:APPDATA, $env:LOCALAPPDATA)) {
        if (-not $x) { continue }
        $x = $x.TrimEnd('\')
        # Сама общая папка или любая над ней.
        if ($p -ieq $x -or $x.StartsWith($p + '\', [StringComparison]::OrdinalIgnoreCase)) { return $false }
    }
    if ($env:LOCALAPPDATA -and $p -ieq (Join-Path $env:LOCALAPPDATA 'Programs')) { return $false }
    return $true
}

function Get-ProcessesInFolder {
    # Программы нашего сеанса, запущенные из папки. Себя и своих родителей не возвращаем.
    param([string]$Folder, $Processes = $null, $Own = $null)
    if (-not (Test-ProgramFolder $Folder)) { return @() }
    if ($null -eq $Processes) { $Processes = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue) }
    if ($null -eq $Own) { $Own = @(Get-OwnProcessIds) }
    $sid = [System.Diagnostics.Process]::GetCurrentProcess().SessionId
    $pre = $Folder.TrimEnd('\') + '\'
    return @($Processes | Where-Object {
        $_.ExecutablePath -and [int]$_.SessionId -eq $sid -and $Own -notcontains [int]$_.ProcessId -and
        ([string]$_.ExecutablePath).StartsWith($pre, [StringComparison]::OrdinalIgnoreCase)
    })
}

function Find-OpenPrograms {
    # Фон. Какие из программ (@{ Id; Name }) сейчас открыты. Возвращает @{ Id; Name; Folder }.
    param([object[]]$Apps)
    $folders = @{}
    $installed = @(Get-InstalledPrograms)
    $places = @($installed | ForEach-Object { ([string]$_.Location).TrimEnd('\') } | Where-Object { $_ })
    foreach ($p in $installed) {
        $dir = [string]$p.Location
        if (-not (Test-ProgramFolder $dir)) {
            $dir = ''
            if (-not $p.Msi -and $p.Uninstall) {
                try { $dir = Split-Path ([string](Split-CommandLine $p.Uninstall)[0]).Trim('"') -Parent } catch { $dir = '' }
                # Деинсталлятор часто лежит в подпапке программы.
                if ($dir -match '(?i)\\(uninst[^\\]*|_?installer|Installation|helper)$') { $dir = Split-Path $dir -Parent }
            }
        }
        $key = Get-ProgramNameKey -Name $p.Name
        if ($key -and -not $folders.ContainsKey($key) -and (Test-ProgramFolder $dir)) { $folders[$key] = $dir.TrimEnd('\') }
    }
    $procs = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue)
    $own = @(Get-OwnProcessIds)
    $out = @()
    foreach ($a in $Apps) {
        $dir = $folders[(Get-ProgramNameKey -Name $a.Name)]
        if (-not $dir) { continue }
        # Внутри стоят другие программы (Steam с играми, общая D:\Программы) - не закрываем ничего.
        if (@($places | Where-Object { $_.StartsWith($dir + '\', [StringComparison]::OrdinalIgnoreCase) }).Count) { continue }
        if (@(Get-ProcessesInFolder -Folder $dir -Processes $procs -Own $own).Count) { $out += @{ Id = $a.Id; Name = $a.Name; Folder = $dir } }
    }
    return $out
}

function Close-ProgramsGently {
    # Фон. Просит программы закрыться. $true - закрылись все.
    param([int[]]$Ids, [string]$Name = '', [int]$WaitSec = 20)
    $Ids = @($Ids | Where-Object { $_ -gt 4 })
    if (-not $Ids.Count) { return $true }
    if (-not (Initialize-PotatoLock)) { return $false }
    if ($Name) { Write-Log ('     Прошу закрыться: ' + $Name) }
    try { $left = @([PotatoLock]::AskClose([int[]]$Ids, $WaitSec * 1000)) }
    catch { Write-Log ('     Не удалось попросить программу закрыться: ' + $_.Exception.Message) 'warn'; return $false }
    return ($left.Count -eq 0)
}

function Get-FileHolders {
    # Фон. Кто держит файл или папку: @{ Name; Pids; CanClose }, по одной записи на программу.
    param([string]$Path)
    if (-not (Initialize-PotatoLock)) { return @() }
    $own = @(Get-OwnProcessIds)
    $by = [ordered]@{}
    foreach ($a in [PotatoLock]::Who($Path, 2000)) {
        $name = [string]$a.Name
        if ($own -contains $a.Pid) { $name = 'PotatoPC' }
        if (-not $name) { $name = 'процесс ' + $a.Pid }
        if (-not $by.Contains($name)) { $by[$name] = @{ Name = $name; Pids = @(); CanClose = $false } }
        $by[$name].Pids += [int]$a.Pid
        if (@(1, 2) -contains $a.Type -and $own -notcontains $a.Pid) { $by[$name].CanClose = $true }
    }
    return @($by.Values)
}
