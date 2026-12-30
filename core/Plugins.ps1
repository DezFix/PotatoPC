# PotatoPC v7 - плагины-твики (папка scripts\).
#
# Плагин = .ps1 в scripts\<NN Раздел>\NN_имя.ps1 с шапкой из комментариев:
#   # NAME:    название в списке
#   # DESC:    короткое описание
#   # TAGS:    1|2|3 (безопасно / осторожно / рискованно), win11 - только Windows 11,
#              nodomain - не для ПК в домене или с WSUS, nolaptop - не для ноутбуков
#   # ICON:    эмодзи или имя значка (bolt, broom, shield...)
#   # PRESET:  potato,office,game - в какие пресеты входит
#   # CHECK:   (необязательно) выражение PowerShell; $true = твик уже применён.
#              Есть помощники Test-Reg 'HKCU:\...' 'Имя' значение и Test-UacOn
#   # UNDO:    (необязательно) путь к своему скрипту отката относительно scripts\
#   # UNDOFOR: (необязательно) номер раздела для отката, лежащего вне папки «Откат»
#   # TIMEOUT: (необязательно) секунд на выполнение, по умолчанию 300
#
# Откат твика лежит рядом, в подпапке «Откат» его раздела, под тем же именем:
#   scripts\01 Скорость\02_fast_login.ps1  ->  scripts\01 Скорость\Откат\02_fast_login.ps1
# Все откаты раздела вместе = «Откатить раздел». У разовых действий (чистка)
# отката нет - откатывать там нечего.
#
# Скрипт выполняется отдельным процессом powershell.exe от администратора и
# сообщает результат кодом выхода: 0 - успех, иначе ошибка.
# Файлы, которых нет в SHA256SUMS (или изменённые), помечаются как «сторонние».

$script:PluginCache = $null
$script:ManifestCache = $null

function Read-PluginHeader {
    param([string]$Path)
    $meta = @{}
    try {
        $fs = [System.IO.File]::Open($Path, 'Open', 'Read', 'ReadWrite')
        try {
            $sr = New-Object System.IO.StreamReader($fs, [System.Text.Encoding]::UTF8, $true)
            for ($i = 0; $i -lt 25; $i++) {
                $line = $sr.ReadLine()
                if ($null -eq $line) { break }
                if ($line -match '^\s*#\s*([A-Za-z\-]+)\s*:\s*(.*)$') {
                    $k = $Matches[1].ToUpperInvariant()
                    if (-not $meta.ContainsKey($k)) { $meta[$k] = $Matches[2].Trim() }
                }
            }
            $sr.Dispose()
        } finally { $fs.Dispose() }
    } catch {}
    return $meta
}

function Get-ManifestMap {
    if ($null -ne $script:ManifestCache) { return $script:ManifestCache }
    $map = @{}
    try {
        if (Test-Path -LiteralPath $ManifestPath) {
            foreach ($line in [System.IO.File]::ReadAllLines($ManifestPath, [System.Text.Encoding]::UTF8)) {
                if ($line -match '^([0-9A-Fa-f]{64})  (.+)$') { $map[$Matches[2].Replace('/', '\').ToUpperInvariant()] = $Matches[1].ToUpperInvariant() }
            }
        }
    } catch {}
    $script:ManifestCache = $map
    return $map
}

function Get-RepoFileHash {
    # Та же нормализация, что в tools/New-ReleaseHashes.ps1: текст -> LF.
    param([string]$Path)
    $ext = [System.IO.Path]::GetExtension($Path).ToLowerInvariant()
    $text = @('.bat', '.cfg', '.cmd', '.conf', '.cs', '.css', '.csv', '.editorconfig', '.gitattributes', '.gitignore', '.htm', '.html', '.ini', '.js', '.json', '.md', '.ps1', '.psd1', '.psm1', '.toml', '.txt', '.svg', '.xml', '.xaml', '.yaml', '.yml')
    $bytes = [System.IO.File]::ReadAllBytes($Path)
    if ($text -contains $ext -or [System.IO.Path]::GetFileName($Path) -match '^(?i)(license|notice|copying|readme)$') {
        $s = [System.Text.Encoding]::UTF8.GetString($bytes).Replace("`r`n", "`n").Replace("`r", "`n")
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($s)
    }
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { return ([System.BitConverter]::ToString($sha.ComputeHash($bytes))).Replace('-', '') } finally { $sha.Dispose() }
}

function Test-FileInManifest {
    param([string]$Path)
    try {
        $rel = $Path.Substring($AppRoot.Length).TrimStart('\', '/').ToUpperInvariant()
        $map = Get-ManifestMap
        if (-not $map.ContainsKey($rel)) { return $false }
        return ((Get-RepoFileHash -Path $Path) -eq $map[$rel])
    } catch { return $false }
}

function Test-CompanyUpdateHost {
    # Похож ли адрес сервера обновлений на настоящий WSUS организации. «Оптимизаторы» выключают
    # обновления, вписывая сюда пустышку: localhost, 0.0.0.0 или несуществующий сайт.
    param([string]$Url)
    $h = ''
    try { $h = ([uri]$Url.Trim()).Host.ToLowerInvariant() } catch {}
    if (-not $h -or $h -match '^(localhost|127\.|0\.0\.0\.0$|\[?::1?\]?$)') { return $false }
    if ($h -match '^(10\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.)') { return $true }
    if ($h -notmatch '\.') { return $true }
    return ($h -match '\.(local|lan|corp|internal|intra|intranet|domain|ad)$')
}

function Get-PcFacts {
    # Ноутбук ли это и управляет ли им организация. Один запрос на поток.
    if ($script:PcFacts) { return $script:PcFacts }
    $f = @{ Laptop = $false; Managed = $false; Domain = $false }
    try {
        $cs = Get-CimInstance Win32_ComputerSystem -ErrorAction Stop
        $f.Laptop = ([int]$cs.PCSystemType -eq 2)
        $f.Domain = [bool]$cs.PartOfDomain
        $f.Managed = $f.Domain
    } catch {}
    if (-not $f.Laptop) {
        # Батарею показывает и ИБП по USB, поэтому смотрим на корпус, а не на неё.
        try { $f.Laptop = @((Get-CimInstance Win32_SystemEnclosure -ErrorAction Stop).ChassisTypes | Where-Object { @(8, 9, 10, 14, 30, 31, 32) -contains [int]$_ }).Count -gt 0 } catch {}
    }
    if (Test-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' 'UseWUServer' 1) {
        $srv = ''
        try { $srv = [string](Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' -Name WUServer -ErrorAction Stop).WUServer } catch {}
        if (Test-CompanyUpdateHost $srv) { $f.Managed = $true }
    }
    $script:PcFacts = $f
    return $f
}

function Get-PluginBlockReason {
    # Почему твик нельзя применить на этом ПК; пустая строка - можно.
    param([string]$Tags, $Facts, [int]$WindowsMajor)
    if ($Tags -match '(?i)win11' -and $WindowsMajor -lt 11) { return 'Твик только для Windows 11 - на этой системе недоступен' }
    if ($Tags -match '(?i)nodomain' -and $Facts.Managed) { return 'Обновлениями этого ПК управляет организация (домен или WSUS) - твик помешал бы её настройкам' }
    if ($Tags -match '(?i)nolaptop' -and $Facts.Laptop) { return 'Не для ноутбуков: без гибернации при севшей батарее пропадёт несохранённая работа' }
    return ''
}

function Get-Plugins {
    param([switch]$Force)
    if ($script:PluginCache -and -not $Force) { return $script:PluginCache }
    $list = New-Object System.Collections.ArrayList
    $facts = Get-PcFacts
    if (-not (Test-Path -LiteralPath $ScriptsFolder)) { $script:PluginCache = @(); return @() }
    # Папки на «_» - не твики (например, _fixes: разовые починки для вкладки «Ремонт», _workshop: «Мастерская»).
    $files = @(Get-ChildItem -LiteralPath $ScriptsFolder -Filter '*.ps1' -File -Recurse -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName.Substring($ScriptsFolder.Length).TrimStart('\') -notmatch '^_' } | Sort-Object FullName)
    foreach ($f in $files) {
        $h = Read-PluginHeader -Path $f.FullName
        $catDir = $f.Directory
        $inUndoDir = $catDir.Name -match '^(?i)откат$'
        if ($inUndoDir) { $catDir = $catDir.Parent }
        $dir = $catDir.Name
        $catNum = '99'; $catName = 'Другое'
        if ($catDir.FullName.TrimEnd('\') -ne $ScriptsFolder.TrimEnd('\')) {
            if ($dir -match '^(\d{1,2})\s*(.+)$') { $catNum = ('{0:D2}' -f [int]$Matches[1]); $catName = $Matches[2].Trim() }
            else { $catName = $dir }
        }
        $num = 0
        if ($f.BaseName -match '^(\d{1,3})_') { $num = [int]$Matches[1] }
        $tags = [string]$h['TAGS']
        $risk = 2
        if ($tags -match '^\s*([123])') { $risk = [int]$Matches[1] }
        $undoFor = [string]$h['UNDOFOR']
        if ($inUndoDir -and -not $undoFor) { $undoFor = $catNum }
        $isUndo = $inUndoDir -or [bool]$undoFor -or ($catName -match '(?i)^откат')
        $timeout = 300
        if ([string]$h['TIMEOUT'] -match '^\d+$') { $timeout = [int]$h['TIMEOUT'] }
        $presets = @()
        if ($h['PRESET']) { $presets = @(([string]$h['PRESET']).Split(',') | ForEach-Object { $_.Trim().ToLowerInvariant() } | Where-Object { $_ }) }
        $rel = $f.FullName.Substring($ScriptsFolder.Length).TrimStart('\')
        $block = Get-PluginBlockReason -Tags $tags -Facts $facts -WindowsMajor $WindowsMajorVersion
        $name = [string]$h['NAME']
        if (-not $name) { $name = ($f.BaseName -replace '^\d+_', '' -replace '_', ' ') }
        [void]$list.Add([pscustomobject]@{
            Id        = $rel
            Path      = $f.FullName
            Name      = $name
            Desc      = [string]$h['DESC']
            Icon      = [string]$h['ICON']
            Risk      = $risk
            Win11Only = ($tags -match '(?i)win11')
            Presets   = $presets
            Check     = [string]$h['CHECK']
            Undo      = [string]$h['UNDO']
            UndoId    = ''
            FileName  = $f.Name
            InUndoDir = $inUndoDir
            UndoFor   = @(($undoFor -split '[,\s]+') | Where-Object { $_ } | ForEach-Object { '{0:D2}' -f [int]$_ })
            IsUndo    = $isUndo
            Timeout   = $timeout
            CatNum    = $catNum
            Category  = $catName
            Num       = $num
            Trusted   = (Test-FileInManifest -Path $f.FullName)
            Applicable = (-not $block)
            BlockReason = $block
        })
    }
    # Твик -> его откат: тот же файл в подпапке «Откат» раздела или путь из # UNDO:.
    $byId = @{}
    foreach ($p in $list) { $byId[$p.Id] = $p }
    foreach ($p in @($list | Where-Object { -not $_.IsUndo })) {
        $u = $null
        if ($p.Undo) { $u = $byId[($p.Undo -replace '/', '\').TrimStart('\')] }
        if (-not $u) { $u = @($list | Where-Object { $_.InUndoDir -and $_.CatNum -eq $p.CatNum -and $_.FileName -ieq $p.FileName } | Select-Object -First 1)[0] }
        if ($u) { $p.UndoId = $u.Id }
    }
    $script:PluginCache = @($list | Sort-Object CatNum, Num, Name)
    return $script:PluginCache
}

function Test-Reg {
    # Помощник для # CHECK: значение реестра равно ожидаемому.
    param([string]$Path, [string]$Name, $Value)
    try {
        $v = (Get-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction Stop).$Name
        if ($Value -is [int] -or $Value -is [long]) { return ([long]$v -eq [long]$Value) }
        return ([string]$v -eq [string]$Value)
    } catch { return $false }
}

function Test-UacOn {
    # Ползунок UAC на «Никогда не уведомлять» оставляет EnableLUA=1, но пишет
    # ConsentPromptBehaviorAdmin=0: программы получают права администратора молча.
    $k = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
    return ((Test-Reg $k 'EnableLUA' 1) -and -not (Test-Reg $k 'ConsentPromptBehaviorAdmin' 0))
}

function Get-PluginStates {
    # Фон. Для плагинов с # CHECK: $true / $false / $null (не проверить).
    param($Plugins)
    $states = @{}
    foreach ($p in @($Plugins)) {
        if (-not $p.Check) { continue }
        try {
            $sb = [scriptblock]::Create($p.Check)
            $r = & $sb
            $states[$p.Id] = [bool]$r
        } catch { $states[$p.Id] = $null }
    }
    return $states
}

function Get-LastApplied {
    # Последний успешный запуск каждого плагина по журналу истории (он идёт от новых к старым).
    # Если после запуска твик откатили - он не применён.
    $undoOf = @{}
    foreach ($p in @(Get-Plugins)) { if ($p.UndoId) { $undoOf[$p.UndoId] = $p.Id } }
    $map = @{}; $undone = @{}
    foreach ($h in (Get-History -Last 2000)) {
        if ($h.Kind -ne 'plugin' -or $h.Result -ne 'ok' -or -not $h.Ref) { continue }
        $ref = [string]$h.Ref
        if ($undoOf.ContainsKey($ref)) { $undone[$undoOf[$ref]] = $true }
        if (-not $map.ContainsKey($ref) -and -not $undone.ContainsKey($ref)) { $map[$ref] = $h.Time }
    }
    return $map
}

function Invoke-Plugin {
    # Фон. Один скрипт отдельным процессом. Возвращает $true при коде 0.
    param($Plugin)
    $path = [string]$Plugin.Path
    if (-not (Test-Path -LiteralPath $path)) { Write-Log ('Нет файла: ' + $path) 'err'; return $false }
    $exe = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $q = $path.Replace("'", "''")
    $cmd = "[Console]::OutputEncoding=[System.Text.Encoding]::UTF8; `$env:POTATOPC_DATA='" + ([string]$DataRoot).Replace("'", "''") + "'; & '" + $q + "'; exit `$LASTEXITCODE"
    $argLine = '-NoProfile -NonInteractive -ExecutionPolicy Bypass -Command "' + $cmd.Replace('"', '\"') + '"'
    $r = Invoke-ProcessLive -FilePath $exe -Arguments $argLine -TimeoutSec ([int]$Plugin.Timeout) -Encoding utf8 -Prefix '     '
    if ($r.Cancelled) { Write-Log 'Остановлено пользователем' 'warn'; return $false }
    if ($r.TimedOut) { Write-Log ('Скрипт не уложился в ' + $Plugin.Timeout + ' с и был остановлен') 'err'; return $false }
    return ($r.Code -eq 0)
}

function Invoke-PluginBatch {
    # Фон. Пачка плагинов с журналом и историей. Возвращает сводку.
    param($Plugins, [bool]$RestorePoint = $true, [string]$Title = 'Применение твиков')
    $list = @($Plugins)
    $ok = 0; $fail = 0; $failed = @()
    Write-Log ($Title + ': ' + $list.Count) 'head'
    if ($RestorePoint) { Set-JobProgress -1 'Точка восстановления...'; [void](New-RestorePoint -Description ('PotatoPC: ' + $Title)) }
    $i = 0
    foreach ($p in $list) {
        if (Test-JobCancel) { Write-Log 'Остановлено пользователем' 'warn'; break }
        $i++
        Set-JobProgress (($i - 1) / [Math]::Max(1, $list.Count)) $p.Name
        Write-Log ('[' + $i + '/' + $list.Count + '] ' + $p.Name)
        $started = Get-Date
        $res = Invoke-Plugin -Plugin $p
        $secs = [int]((Get-Date) - $started).TotalSeconds
        if ($res) { $ok++; Write-Log ('Готово (' + $secs + ' с)') 'ok'; Add-History -Kind 'plugin' -Name $p.Name -Ref $p.Id }
        else { $fail++; $failed += $p.Name; Add-History -Kind 'plugin' -Name $p.Name -Result 'fail' -Ref $p.Id }
    }
    Set-JobProgress 1 ''
    $sum = 'Выполнено: ' + $ok + ' из ' + $list.Count
    if ($fail -gt 0) { Write-Log ($sum + '; с ошибкой: ' + ($failed -join ', ')) 'warn' } else { Write-Log $sum 'ok' }
    return @{ Ok = $ok; Fail = $fail; Failed = $failed }
}

function Get-PluginChanges {
    <#
      Что меняет скрипт твика - по его тексту, без запуска: значения реестра, службы,
      задачи планировщика, приложения и системные команды. Это подсказка для человека:
      пути из переменных и циклов разбираются не всегда, тогда показываем раздел реестра.
    #>
    param([string]$Path)
    $out = @{ Values = @(); Keys = @(); Services = @(); Tasks = @(); Apps = @(); Commands = @(); Snapshot = $false }
    try { $src = [System.IO.File]::ReadAllText($Path, [System.Text.Encoding]::UTF8) } catch { return $out }
    # Без комментариев и шапки: токенизатор PowerShell знает, где комментарий, а где строка.
    $errs = $null
    $tokens = @([System.Management.Automation.PSParser]::Tokenize($src, [ref]$errs))
    $sb = New-Object System.Text.StringBuilder
    $pos = 0
    foreach ($t in $tokens) {
        if ($t.Type -ne 'Comment') { continue }
        [void]$sb.Append($src.Substring($pos, $t.Start - $pos)); $pos = $t.Start + $t.Length
    }
    [void]$sb.Append($src.Substring($pos))
    $code = $sb.ToString()
    $strings = @($tokens | Where-Object { $_.Type -eq 'String' } | ForEach-Object { [string]$_.Content })
    $out.Snapshot = $code -match 'Save-Snapshot\s+'
    $hk = '(?:HKLM|HKCU|HKCR|HKU|HKEY_[A-Z_]+):?\\[^"''\r\n]+'
    # Переменные с путями реестра: $k = "HKLM:\..."
    $vars = @{}
    foreach ($m in [regex]::Matches($code, '(?m)\$(\w+)\s*=\s*["''](' + $hk + ')["'']')) { $vars[$m.Groups[1].Value] = $m.Groups[2].Value }
    $vals = New-Object System.Collections.ArrayList
    $seen = @{}
    $addVal = {
        param($p, $n, $v)
        $key = ($p + '|' + $n).ToLowerInvariant()
        if ($seen.ContainsKey($key)) { return }
        $seen[$key] = $true
        [void]$vals.Add((($p -replace '\$\w+', '*') + '  →  ' + $n + $(if ($v -ne '') { ' = ' + $v } else { '' })))
    }
    # "путь", "имя", значение - и в Set-Reg, и в массивах @("путь", 'имя', 1).
    foreach ($m in [regex]::Matches($code, '["''](' + $hk + ')["'']\s*,?\s*["'']([^"''\r\n]+)["'']\s*,?\s*(-?\d+|["''][^"''\r\n]*["''])?')) {
        & $addVal $m.Groups[1].Value $m.Groups[2].Value ([string]$m.Groups[3].Value).Trim('"', "'")
    }
    foreach ($m in [regex]::Matches($code, '(?:Set-Reg|Set-ItemProperty\s+(?:-LiteralPath|-Path)?)\s+\$(\w+)\s+(?:-Name\s+)?["'']([^"''\r\n]+)["'']\s*(?:-Value\s+)?(-?\d+|["''][^"''\r\n]*["''])?')) {
        if ($vars.ContainsKey($m.Groups[1].Value)) { & $addVal $vars[$m.Groups[1].Value] $m.Groups[2].Value ([string]$m.Groups[3].Value).Trim('"', "'") }
    }
    $out.Values = @($vals)
    $covered = @($vals | ForEach-Object { ($_ -split '  →  ')[0].ToLowerInvariant() })
    $out.Keys = @([regex]::Matches($code, $hk) | ForEach-Object { $_.Value.TrimEnd('\') -replace '\$\w+', '*' } | Where-Object { $covered -notcontains $_.ToLowerInvariant() } | Select-Object -Unique)
    # Службы: строки скрипта, которые совпадают с именами служб этого ПК (если скрипт вообще трогает службы).
    if ($code -match '(?i)Set-Service|Stop-Service|sc(\.exe)?\s+config|\\Services\\') {
        $names = @{}
        try { foreach ($s in @(Get-Service -ErrorAction SilentlyContinue)) { $names[$s.Name.ToLowerInvariant()] = $s.DisplayName } } catch {}
        $out.Services = @($strings | Where-Object { $_ -match '^[\w\.\-]{3,60}$' -and $names.ContainsKey($_.ToLowerInvariant()) } | Select-Object -Unique | ForEach-Object { $_ + ' (' + $names[$_.ToLowerInvariant()] + ')' })
    }
    $out.Tasks = @(@([regex]::Matches($code, '(?i)-TaskName\s+["'']([^"'']+)["'']') | ForEach-Object { $_.Groups[1].Value }) + @([regex]::Matches($code, '(?i)/tn\s+\\?["'']?([^"''\r\n]+?)\\?["'']?(\s|$)') | ForEach-Object { $_.Groups[1].Value }) + @($strings | Where-Object { $_ -match '^\\Microsoft\\Windows\\.+' }) | Select-Object -Unique)
    if ($code -match '(?i)Appx') {
        $out.Apps = @($strings | Where-Object { $_ -match '^\*?[A-Za-z][\w]*\.[\w\.\*]+$' -and $_ -notmatch '(?i)\.(ps1|exe|dll|json|txt|cpl|msc|log)$' -and $_ -notmatch '^(?i)(HK|System\.|Microsoft\.Win32|Microsoft\.PowerShell)' } | Select-Object -Unique)
    }
    # Команды: прямой вызов или обёртка вида Invoke-Powercfg. Вызов самой обёртки (@PcArgs) пропускаем.
    $out.Commands = @([regex]::Matches($code, '(?im)^\s*(?:\$\w+\s*=\s*)?(?:\(\s*)?(?:&\s*)?(?:Invoke-)?["'']?(powercfg|bcdedit|dism|netsh|fsutil|reg|sc|schtasks|wevtutil|compact)(?:\.exe)?["'']?\s+([^\r\n|;>)]{1,90})') |
        Where-Object { $_.Groups[2].Value -notmatch '^\s*[@$]\w+\s*\d?\s*$' } |
        ForEach-Object { ($_.Groups[1].Value.ToLowerInvariant() + ' ' + ($_.Groups[2].Value -replace '\s+\d$', '')).Trim() } | Select-Object -Unique -First 12)
    return $out
}

function Get-UndoPlugin {
    # Откат одного твика (или $null, если у твика его нет - разовое действие).
    param([string]$Id)
    $p = @(Get-Plugins | Where-Object { $_.Id -eq $Id } | Select-Object -First 1)[0]
    if (-not $p -or -not $p.UndoId) { return $null }
    return @(Get-Plugins | Where-Object { $_.Id -eq $p.UndoId } | Select-Object -First 1)[0]
}

function Get-UndoPlugins {
    param([string]$CatNum = '')
    $all = @(Get-Plugins | Where-Object { $_.IsUndo })
    if (-not $CatNum) { return $all }
    return @($all | Where-Object { $_.UndoFor -contains $CatNum })
}

function Request-Reboot {
    param([int]$DelaySec = 60, [string]$Reason = 'PotatoPC', [switch]$Shutdown)
    $what = if ($Shutdown) { 'Выключение' } else { 'Перезагрузка' }
    try {
        $exe = Join-Path $env:WINDIR 'System32\shutdown.exe'
        $mode = if ($Shutdown) { '/s' } else { '/r' }
        $act = if ($Shutdown) { 'ВЫКЛЮЧЕН' } else { 'ПЕРЕЗАГРУЖЕН' }
        $msg = $Reason + '. Компьютер будет ' + $act + ' через ' + $DelaySec + ' сек. Сохраните открытые файлы. Отменить: Win+R -> shutdown /a'
        Start-Process -FilePath $exe -ArgumentList @($mode, '/t', [string]$DelaySec, '/c', ('"' + $msg + '"')) -WindowStyle Hidden
        Write-Log ($what + ' через ' + $DelaySec + ' с. Отменить: shutdown /a') 'warn'
    } catch { Write-Log ($what + ' не запланировано: ' + $_.Exception.Message) 'err' }
}
