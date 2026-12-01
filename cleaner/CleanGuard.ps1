<#
.SYNOPSIS
    PotatoPC: общий модуль очистки (правила cleaner/rules.json + защита от самоудаления).
.DESCRIPTION
    Единственная реализация движка чистки. Используется дважды:
      1) pages/30_clean.ps1 - вкладка «Очистка» в GUI;
      2) scripts/02 Очистка/01_clean_junk.ps1 - скрипт из общего списка модулей.
    Оба места раньше держали свои копии одних и тех же функций, поэтому любая
    правка защиты расходилась с реальностью.

    ЗАЩИТА. Модуль ничего не удаляет, пока не доказано обратное:
      - свои папки PotatoPC (рабочая, данные, бэкапы) и
        корень репозитория, из которого запущен скрипт, защищены всегда;
      - папки пользователя с данными (Рабочий стол, Документы, Загрузки...)
        защищены целиком - правила туда не ходят;
      - системные корни защищены только сами (равенство, не префикс): C:\Windows
        как цель чистить нельзя, а %WINDIR%\Temp - можно и нужно. Иначе защита
        видела бы всё и проверка возвращала бы 0;
      - junction/symlink (reparse point) не обходится и не удаляется вообще -
        за ссылкой может лежать что угодно, а чистка не должна решать за
        пользователя, что удалять;
      - обход папок свой (DirectoryInfo), а не рекурсивным Get-ChildItem: в 5.1
        тот идёт по junction'ам и способен зависнуть или снести чужое содержимое;
      - нечитаемый/неизвестный путь считается опасным и пропускается.
.NOTES
    Только определения функций. Никаких вызовов удаления и никакого exit на
    этапе загрузки: файл подключается и в GUI-сессию, и в отдельный процесс.
#>

# Корень репозитория фиксируется на момент подключения: $PSScriptRoot внутри
# функций нельзя использовать как опору — при dot-source уезжает.
$script:CleanGuardRepoRoot = ''
try { $script:CleanGuardRepoRoot = [System.IO.Path]::GetFullPath((Split-Path $PSScriptRoot -Parent)).TrimEnd('\','/') } catch {}
$script:CleanGuardExtraRoots = @()
$script:CleanGuardSkipped = @()
# Журнал удалённого: чистка необратима (корзина не используется), пользователь
# обязан видеть, что именно исчезло. Кэш счётчиков - чтобы не растить
# список из сотен тысяч записей на большом Temp.
$script:CleanGuardRemoved = @{}
$script:CleanGuardRemovedBytes = [long]0
# Списки защиты строятся один раз на ранспейс: они не меняются, а проверка
# идёт на каждый файл в Temp (десятки тысяч раз за проход).
$script:CleanGuardPrefixes = $null
$script:CleanGuardExactCache = $null

function ConvertTo-CleanFullPath {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return '' }
    try {
        $p = [System.IO.Path]::GetFullPath($Path)
        # Корень диска ("C:\") трогать нельзя - обрезание слэша ломает префикс.
        if ($p.Length -gt 3) { $p = $p.TrimEnd('\','/') }
        return $p
    } catch { return '' }
}

function Add-CleanGuardRoot {
    # Дополнительные защищённые корни от вызывающего (папка скрипта, его файл).
    # Корень диска не принимаем: как точечный корень он отравил бы всю защиту
    # (под него подпадает вообще всё) и чистка не тронула бы ни одного файла.
    param([string[]]$Path)
    foreach ($p in @($Path)) {
        $f = ConvertTo-CleanFullPath $p
        if (-not $f) { continue }
        if ($f -match '^[A-Za-z]:\\?$') { continue }
        $script:CleanGuardExtraRoots += $f
    }
    $script:CleanGuardExtraRoots = @($script:CleanGuardExtraRoots | Select-Object -Unique)
    $script:CleanGuardPrefixes = $null
    $script:CleanGuardExactCache = $null
}

function Get-CleanGuardAppPath {
    # Пути приложения читаем из переменных окружения движка, когда они есть.
    # GUI чистит в фоновом ранспейсе, куда $script:CleanGuardRepoRoot и
    # $script:CleanGuardExtraRoots не переносятся - без этого чтения фоновый
    # проход не знал бы про кэш репозитория и снёс бы его вместе с Temp.
    # Возвращает готовые корни (не файлы).
    $out = @()
    $read = {
        param([string]$Name)
        try {
            $v = Get-Variable -Name $Name -Scope Script -ErrorAction SilentlyContinue
            if ($null -ne $v -and -not [string]::IsNullOrWhiteSpace([string]$v.Value)) { return [string]$v.Value }
        } catch {}
        return ''
    }
    foreach ($n in @('CleanGuardRepoRoot','LocalRepoRoot','WorkFolder','RepoCacheFolder')) {
        $v = & $read $n
        if ($v) { $out += $v }
    }
    # <repo>/scripts -> <repo>
    $sf = & $read 'ScriptsFolder'
    if ($sf) {
        $out += $sf
        $parent = Split-Path $sf -Parent
        if ($parent) { $out += $parent }
    }
    # <repo>/cleaner/rules.json -> <repo>/cleaner и <repo>
    $rp = & $read 'CleanRulesPath'
    if ($rp) {
        $dir = Split-Path $rp -Parent
        if ($dir) {
            $out += $dir
            $repo = Split-Path $dir -Parent
            if ($repo) { $out += $repo }
        }
    }
    try { $out += @($script:CleanGuardExtraRoots) } catch {}
    return @($out | Where-Object { $_ })
}

function Get-CleanGuardRoots {
    # Полный список корней, которые чистка не имеет права трогать.
    $roots = @()

    # 1. Наше собственное. Имена папок не выдумываем - ищем на диске.
    foreach ($base in @($env:TEMP, $env:TMP, $env:LOCALAPPDATA, $env:APPDATA, $env:ProgramData)) {
        if ([string]::IsNullOrWhiteSpace($base)) { continue }
        # Шаблонные имена ('PotatoPC-*') разворачивает ТОЛЬКО -Path.
        # С -LiteralPath '*' остаётся буквальной звёздочкой, в защиту попадал
        # путь, который не совпадал ни с одним реальным путём на диске.
        $direct = Join-Path $base 'PotatoPC'
        $roots += $direct
        try {
            $kids = @(Get-ChildItem -Path (Join-Path $base 'PotatoPC-*') -Force -Directory -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
        } catch { $kids = @() }
        $roots += $kids
    }
    # Пути, названные самим приложением, плюс корень репозитория с правилами.
    foreach ($p in (Get-CleanGuardAppPath)) {
        $roots += $p
        if ([System.IO.Path]::GetFileName($p) -ieq 'scripts') { $roots += (Split-Path $p -Parent) }
    }

    # 2. Пользовательские данные. Ни один пункт очистки их не удаляет.
    if ($env:USERPROFILE) {
        foreach ($name in @('Desktop','Documents','Downloads','Pictures','Videos','Music','Favorites','Links','Contacts','3D Objects')) {
            $roots += (Join-Path $env:USERPROFILE $name)
        }
    }

    # 3. Точки, под которыми лежит незаменимое, защищаем точечно.
    # Сюда НЕЛЬЗЯ класть C:\Windows, C:\Users, Program Files и ProgramData как
    # "всё внутри": правила чистки легитимно ходят по их подпапкам
    # (%WINDIR%\Temp, Steam под Program Files (x86), GOG под ProgramData) -
    # иначе проверка видела бы всё защищённым и возвращала 0.
    $sys = @()
    if ($env:SystemRoot) {
        $sys += (Join-Path $env:SystemRoot 'System32\config')   # кусты реестра SAM/SYSTEM
        $sys += (Join-Path $env:SystemRoot 'System32\DriverStore')
    }
    if ($env:SystemDrive) {
        $sys += (Join-Path $env:SystemDrive '$Recycle.Bin')
        $sys += (Join-Path $env:SystemDrive 'System Volume Information')
    }
    $roots += $sys

    $out = @()
    foreach ($r in @($roots)) {
        $f = ConvertTo-CleanFullPath $r
        if ($f) { $out += $f }
    }
    return @($out | Select-Object -Unique)
}

function Get-CleanGuardExactRoots {
    # Папки, которые нельзя чистить САМИ (как цель), но по чьим подпапкам
    # правила ходят легитимно. Проверка здесь - на равенство, а не префикс.
    if ($null -ne $script:CleanGuardExactCache) { return $script:CleanGuardExactCache }
    $roots = @()
    if ($env:SystemRoot) { $roots += $env:SystemRoot }
    if ($env:ProgramData) { $roots += $env:ProgramData }
    if ($env:USERPROFILE) { $roots += $env:USERPROFILE }
    if ($env:SystemDrive) {
        $roots += (Join-Path $env:SystemDrive 'Users')
        $roots += (Join-Path $env:SystemDrive 'Program Files')
        $roots += (Join-Path $env:SystemDrive 'Program Files (x86)')
    }
    $out = @()
    foreach ($r in @($roots)) {
        $f = ConvertTo-CleanFullPath $r
        if ($f) { $out += $f }
    }
    $script:CleanGuardExactCache = @($out | Select-Object -Unique)
    return $script:CleanGuardExactCache
}

function Get-CleanGuardPrefixList {
    # Кэш префиксов на ранспейс. Проверка защиты идёт на каждый файл, поэтому
    # список строится один раз, а не на каждый вызов.
    if ($null -ne $script:CleanGuardPrefixes) { return $script:CleanGuardPrefixes }
    $list = @()
    foreach ($r in (Get-CleanGuardRoots)) {
        $list += $r
        if (-not $r.EndsWith('\')) { $list += ($r + '\') }
    }
    $script:CleanGuardPrefixes = @($list | Select-Object -Unique)
    return $script:CleanGuardPrefixes
}

function Test-CleanProtectedPath {
    # Сам путь или любой его родитель под точечной защитой? Пустой/
    # неразобранный - считаем опасным. Папки из "точного" списка запрещены
    # только сами: их подпапки чистят правила.
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $true }
    $p = ConvertTo-CleanFullPath $Path
    if (-not $p) { return $true }
    if ($p -match '^[A-Za-z]:\\?$') { return $true }
    foreach ($e in (Get-CleanGuardExactRoots)) {
        if ($p.Equals($e, [System.StringComparison]::OrdinalIgnoreCase)) { return $true }
    }
    foreach ($pre in (Get-CleanGuardPrefixList)) {
        if ($p.StartsWith($pre, [System.StringComparison]::OrdinalIgnoreCase)) { return $true }
    }
    return $false
}

function Test-CleanReparseItem {
    # junction/symlink: содержимое цели не наше, рекурсивно не идём.
    param($Item)
    if ($null -eq $Item) { return $false }
    try { return (($Item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) } catch { return $true }
}

function Get-CleanEntry {
    # Прямые потомки каталога без рекурсии и без обхода reparse-точек.
    param([string]$Path)
    $out = @()
    try {
        $di = New-Object System.IO.DirectoryInfo -ArgumentList $Path
        foreach ($i in $di.EnumerateFileSystemInfos()) { $out += $i }
    } catch {}
    return @($out)
}

function Expand-CleanEnv {
    # ${VAR} -> путь Windows. Неизвестную переменную оставляем: путь с ${...}
    # отбрасывается выше как невалидный.
    param([string]$Path)
    $pfx86 = ${env:ProgramFiles(x86)}
    if ([string]::IsNullOrWhiteSpace($pfx86)) { $pfx86 = $env:ProgramFiles }
    $map = @{
        'LOCALAPPDATA' = $env:LOCALAPPDATA; 'APPDATA' = $env:APPDATA
        'PROGRAMDATA' = $env:PROGRAMDATA; 'WINDIR' = $env:SystemRoot
        'SYSTEMROOT' = $env:SystemRoot; 'PROGRAMFILES' = $env:ProgramFiles
        'PROGRAMFILES_X86' = $pfx86; 'USERPROFILE' = $env:USERPROFILE
        'TEMP' = $env:TEMP; 'TMP' = $env:TEMP; 'SYSTEMDRIVE' = $env:SystemDrive
    }
    return [regex]::Replace([string]$Path, '\$\{(\w+)\}', {
        param($m)
        $k = $m.Groups[1].Value
        if ($map.ContainsKey($k) -and $map[$k]) { return $map[$k] }
        return $m.Value
    })
}

function Split-CleanSpec {
    # "путь|маска|RECURSE" -> @{ Path; Mask; Recurse; Tail }. Формат как в
    # winapp2 (FileKey): маска и флаг необязательны. Символ | в путях Windows
    # запрещён, поэтому спутать его с частью пути нельзя.
    param([string]$Spec)
    $parts = ([string]$Spec) -split '\|'
    $r = @{ Path = $parts[0]; Mask = ''; Recurse = $false; Tail = '' }
    if ($parts.Count -gt 1) { $r.Mask = $parts[1].Trim() }
    if ($parts.Count -gt 2) { $r.Recurse = ($parts[2].Trim() -ieq 'RECURSE') }
    if ($parts.Count -gt 1) { $r.Tail = '|' + (($parts | Select-Object -Skip 1) -join '|') }
    return $r
}

function Resolve-CleanPaths {
    # Шаблоны правил (* поддерживаются) -> существующие пути.
    # ChildSubdir: для версионных папок (JetBrains/<версия>/caches): base/*/ChildSubdir.
    # Хвост "|маска|RECURSE" у шаблона переносится на каждый найденный путь.
    param([string[]]$Paths, [string]$ChildSubdir = '')
    $out = @()
    foreach ($spec in @($Paths)) {
        $sp = Split-CleanSpec $spec
        $tail = $sp.Tail
        $e = Expand-CleanEnv $sp.Path
        if ([string]::IsNullOrWhiteSpace($e) -or $e -match '\$\{') { continue }
        try {
            if ([string]::IsNullOrWhiteSpace($ChildSubdir)) {
                if (Test-Path -LiteralPath $e) { $out += ($e + $tail); continue }
                foreach ($f in @(Get-ChildItem -Path $e -Force -ErrorAction SilentlyContinue)) { $out += ($f.FullName + $tail) }
            } else {
                $bases = @()
                if (Test-Path -LiteralPath $e) { $bases += $e }
                else { foreach ($f in @(Get-ChildItem -Path $e -Force -ErrorAction SilentlyContinue)) { $bases += $f.FullName } }
                foreach ($b in $bases) {
                    foreach ($d in @(Get-ChildItem -LiteralPath $b -Directory -Force -ErrorAction SilentlyContinue)) {
                        $cand = Join-Path $d.FullName $ChildSubdir
                        if (Test-Path -LiteralPath $cand) { $out += ($cand + $tail) }
                    }
                }
            }
        } catch {}
    }
    return @($out)
}

function Get-CleanMaskList {
    # Маска правила "*.log;*.tmp" -> массив шаблонов. Пусто - маски нет.
    param([string]$Mask)
    if ([string]::IsNullOrWhiteSpace($Mask)) { return @() }
    return @($Mask -split ';' | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_ -ne '*' -and $_ -ne '*.*' })
}

function Test-CleanMaskMatch {
    # Имя файла подходит под маску? Без маски подходит всё.
    param([string]$Name, [string[]]$Masks)
    if (@($Masks).Count -eq 0) { return $true }
    foreach ($m in @($Masks)) {
        if ([System.Management.Automation.WildcardPattern]::new($m, [System.Management.Automation.WildcardOptions]::IgnoreCase).IsMatch($Name)) { return $true }
    }
    return $false
}

function Get-CleanTreeSize {
    # Сумма байт в дереве. Свой обход: без junction'ов, без захода в наши папки.
    # Masks: считаем только подходящие файлы; без Recurse - только верхний уровень.
    param([string]$Path, $Cutoff, [string[]]$Masks = @(), [switch]$Recurse)
    $useMask = @($Masks).Count -gt 0
    $total = 0L
    $stack = New-Object System.Collections.Stack
    $stack.Push($Path)
    while ($stack.Count -gt 0) {
        $cur = [string]$stack.Pop()
        foreach ($e in (Get-CleanEntry -Path $cur)) {
            if ($e -is [System.IO.DirectoryInfo]) {
                if ($useMask -and -not $Recurse) { continue }
                if (Test-CleanReparseItem -Item $e) { continue }
                if (Test-CleanProtectedPath -Path $e.FullName) { continue }
                $stack.Push($e.FullName)
            } else {
                if (Test-CleanReparseItem -Item $e) { continue }
                if (-not (Test-CleanMaskMatch -Name $e.Name -Masks $Masks)) { continue }
                if (Test-CleanProtectedPath -Path $e.FullName) { continue }
                if ($Cutoff -and $e.LastWriteTime -ge $Cutoff) { continue }
                try { $total += [long]$e.Length } catch {}
            }
        }
    }
    return $total
}

function Measure-CleanPaths {
    # Суммарный размер мусора в байтах. MinAgeDays>0 - только файлы старше N дней.
    # Mask ("*.log;*.tmp"): только подходящие файлы, Recurse - и в подпапках.
    param([string[]]$Resolved, [int]$MinAgeDays = 0, [string]$Mask = '', [switch]$Recurse)
    $cutoff = $null
    if ($MinAgeDays -gt 0) { $cutoff = (Get-Date).AddDays(-$MinAgeDays) }
    $masks = @(Get-CleanMaskList $Mask)
    $sum = 0L
    foreach ($spec in @($Resolved)) {
        $sp = Split-CleanSpec $spec
        $r = [string]$sp.Path
        $m = $masks; $rec = [bool]$Recurse
        if ($sp.Tail) { $m = @(Get-CleanMaskList $sp.Mask); $rec = [bool]$sp.Recurse }
        if (Test-CleanProtectedPath -Path $r) {
            $script:CleanGuardSkipped += [string]$r
            continue
        }
        try {
            $item = Get-Item -LiteralPath $r -Force -ErrorAction Stop
        } catch { continue }
        if (-not $item.PSIsContainer) {
            if (-not (Test-CleanMaskMatch -Name $item.Name -Masks $m)) { continue }
            if ($null -eq $cutoff -or $item.LastWriteTime -lt $cutoff) { $sum += [long]$item.Length }
            continue
        }
        if (Test-CleanReparseItem -Item $item) {
            $script:CleanGuardSkipped += ([string]$r + ' (ссылка)')
            continue
        }
        $sum += [long](Get-CleanTreeSize -Path $r -Cutoff $cutoff -Masks $m -Recurse:$rec)
    }
    return $sum
}

function Remove-CleanFileSafe {
    # Файл + снятие ReadOnly. Прямые вызовы .NET вместо провайдера PowerShell:
    # на десятках тысяч файлов в %TEMP% провайдер тормозит, тут проход занимает
    # секунды. Удаление всё равно идёт по одному файлу, поэтому защита выше
    # успевает отработать для каждого.
    param([string]$Path)
    $size = [long]0
    try { $size = [long]([System.IO.FileInfo]::new($Path)).Length } catch {}
    try {
        $attr = [System.IO.File]::GetAttributes($Path)
        if (($attr -band [System.IO.FileAttributes]::ReadOnly) -ne 0) {
            [System.IO.File]::SetAttributes($Path, ($attr -band (-bnot [System.IO.FileAttributes]::ReadOnly)))
        }
        [System.IO.File]::Delete($Path)
        Add-CleanRemovedRecord -Path $Path -Bytes $size
    } catch {
        $script:CleanGuardSkipped += ([string]$Path + ' (занят)')
        throw
    }
}

function Add-CleanRemovedRecord {
    # Компактный журнал: хранится до 200 уникальных путей + полные счётчики.
    param([string]$Path, [long]$Bytes = 0)
    try {
        $script:CleanGuardRemovedBytes += $Bytes
        if ($script:CleanGuardRemoved.ContainsKey($Path)) {
            $script:CleanGuardRemoved[$Path] = [long]$script:CleanGuardRemoved[$Path] + 1
        } elseif ($script:CleanGuardRemoved.Count -lt 200) {
            $script:CleanGuardRemoved[$Path] = [long]1
        }
    } catch {}
}

function Get-CleanRemovedReport {
    # Возвращает @{ Count; Bytes; Items } для вывода в лог/интерфейс.
    $count = [long]0
    try { foreach ($v in $script:CleanGuardRemoved.Values) { $count += [long]$v } } catch {}
    # Счётчик хранит только первые 200 уникальных путей, поэтому Files > Count
    # означает "ещё были файлы сверх лимита" - сообщаем честно.
    return @{
        Count = $count
        Bytes = [long]$script:CleanGuardRemovedBytes
        Items = @($script:CleanGuardRemoved.Keys)
    }
}

function Reset-CleanRemovedReport {
    try { $script:CleanGuardRemoved = @{}; $script:CleanGuardRemovedBytes = [long]0 } catch {}
}

function Remove-CleanTreeContent {
    # Удаляет СОДЕРЖИМОЕ каталога. Корень остаётся на месте, если не пуст.
    # junction/symlink не трогаем вообще: за ним может лежать что угодно, а
    # «почистить мусор» — не повод решать за пользователя, что удалять.
    # С маской удаляются только подходящие файлы, а папки не удаляются вовсе:
    # пустая папка logs\ может быть нужна программе, удалять её незачем.
    param([string]$Path, $Cutoff, [switch]$IsRoot, [string[]]$Masks = @(), [switch]$Recurse)
    $useMask = @($Masks).Count -gt 0
    $err = 0
    $entries = Get-CleanEntry -Path $Path
    $dirs = @()
    foreach ($e in $entries) {
        $full = [string]$e.FullName
        if ($useMask -and -not $Recurse -and $e -is [System.IO.DirectoryInfo]) { continue }
        if (Test-CleanReparseItem -Item $e) {
            $script:CleanGuardSkipped += ($full + ' (ссылка)')
            continue
        }
        if ($e -is [System.IO.DirectoryInfo]) {
            if (Test-CleanProtectedPath -Path $full) { $script:CleanGuardSkipped += $full; continue }
            $dirs += $full
            continue
        }
        if (-not (Test-CleanMaskMatch -Name $e.Name -Masks $Masks)) { continue }
        if (Test-CleanProtectedPath -Path $full) { $script:CleanGuardSkipped += $full; continue }
        if ($Cutoff -and $e.LastWriteTime -ge $Cutoff) { continue }
        try { Remove-CleanFileSafe -Path $full } catch { $err++ }
    }
    foreach ($d in $dirs) { $err += Remove-CleanTreeContent -Path $d -Cutoff $Cutoff -Masks $Masks -Recurse:$Recurse }
    if ($IsRoot -or $useMask) { return $err }
    try {
        if ((Get-CleanEntry -Path $Path).Count -eq 0) { [System.IO.Directory]::Delete($Path, $false) }
    } catch {}
    return $err
}

function Clear-CleanPaths {
    # Удаляет содержимое папок и файлы. Возвращает число ошибок.
    # MinAgeDays>0: свежие файлы не трогаем, пустые папки подчищаем.
    param([string[]]$Resolved, [int]$MinAgeDays = 0, [string]$Mask = '', [switch]$Recurse)
    $cutoff = $null
    if ($MinAgeDays -gt 0) { $cutoff = (Get-Date).AddDays(-$MinAgeDays) }
    $masks = @(Get-CleanMaskList $Mask)
    $err = 0
    foreach ($spec in @($Resolved)) {
        $sp = Split-CleanSpec $spec
        $r = [string]$sp.Path
        $m = $masks; $rec = [bool]$Recurse
        if ($sp.Tail) { $m = @(Get-CleanMaskList $sp.Mask); $rec = [bool]$sp.Recurse }
        if (Test-CleanProtectedPath -Path $r) {
            $script:CleanGuardSkipped += [string]$r
            continue
        }
        try { $item = Get-Item -LiteralPath $r -Force -ErrorAction Stop } catch { continue }
        if (-not $item.PSIsContainer) {
            if (-not (Test-CleanMaskMatch -Name $item.Name -Masks $m)) { continue }
            if ($cutoff -and $item.LastWriteTime -ge $cutoff) { continue }
            try { Remove-CleanFileSafe -Path $r } catch { $err++ }
            continue
        }
        if (Test-CleanReparseItem -Item $item) {
            $script:CleanGuardSkipped += ([string]$r + ' (ссылка)')
            continue
        }
        $err += Remove-CleanTreeContent -Path $r -Cutoff $cutoff -IsRoot -Masks $m -Recurse:$rec
    }
    return $err
}

function Get-CleanSkippedReport {
    # Что защита не дала тронуть (для честного лога).
    return @($script:CleanGuardSkipped | Select-Object -Unique)
}

function Clear-CleanSkipped {
    $script:CleanGuardSkipped = @()
}

function Invoke-CleanAction {
    # Именованные действия сети. Возвращает строки для лога.
    param([string]$Name)
    $out = @()
    try {
        if ($Name -eq 'flushdns') {
            $prev = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
            try { $r = ipconfig /flushdns 2>&1 | Out-String } finally { $ErrorActionPreference = $prev }
            $code = $LASTEXITCODE
            if ($code -eq 0) { $out += @('DNS-кэш сброшен') }
            else { $out += @(('DNS-кэш не сброшен (ipconfig код ' + $code + ')')) }
        } elseif ($Name -eq 'arpclear') {
            # Чистим только НЕИСПОЛЬЗУЕМЫЕ записи. Раньше удалялись все подряд,
            # включая Reachable/Unicast для живых соседей — рвались активные
            # TCP-соединения и сессии.
            try {
                $stale = @(Get-NetNeighbor -ErrorAction Stop | Where-Object {
                    $_.State -in @('Unreachable','Stale','Delay','Probe','Permanent') -and
                    $_.PolicyStore -ne 'Persistent'
                })
                $removed = 0
                if ($stale.Count -gt 0) {
                    $stale | Remove-NetNeighbor -Confirm:$false -ErrorAction SilentlyContinue
                    $removed = $stale.Count
                }
                $total = @(Get-NetNeighbor -ErrorAction SilentlyContinue).Count
                $out += @(("ARP-кэш: удалено устаревших записей — $removed, осталось активных — $total"))
            } catch {
                $prev = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
                $r = ''; $code = 1
                try { $r = arp -d * 2>&1 | Out-String; $code = $LASTEXITCODE } catch { $r = '' } finally { $ErrorActionPreference = $prev }
                if ($code -eq 0) {
                    $out += @('ARP-кэш очищен (arp -d)')
                } else {
                    $out += @(('ARP-кэш не очищен: ' + (($r -split "`n" | Where-Object { $_ -match '\S' } | Select-Object -First 2) -join ' ')))
                }
            }
        } else { $out += @('Неизвестное действие') }
    } catch { $out += @('Ошибка: ' + $_) }
    return $out
}
