# Тесты PotatoPC v7 (Pester 5).
#   Install-Module Pester -Scope CurrentUser -Force -SkipPublisherCheck
#   Invoke-Pester .\tests
# Проверяют то, что ломается чаще всего: синтаксис, шапки плагинов, кодировку,
# страницы, XAML и разбор вывода winget. Окно не открывают.

BeforeAll {
    $script:Root = Split-Path $PSScriptRoot -Parent
    $script:CoreDir = Join-Path $Root 'core'
    $script:AppRoot = $Root
    . (Join-Path $CoreDir 'Config.ps1')
    . (Join-Path $CoreDir 'Runtime.ps1')
    . (Join-Path $CoreDir 'Plugins.ps1')
    . (Join-Path $CoreDir 'Locks.ps1')
    . (Join-Path $CoreDir 'Winget.ps1')
    . (Join-Path $CoreDir 'GitHub.ps1')
    . (Join-Path $CoreDir 'Workshop.ps1')
    . (Join-Path $CoreDir 'Profiles.ps1')
    $script:AllPs1 = @(Get-ChildItem -LiteralPath $Root -Recurse -Filter '*.ps1' -File | Where-Object { $_.FullName -notmatch '[\\/](_archive_v6|\.git)[\\/]' })
    $script:Plugins = @(Get-Plugins -Force)
}

Describe 'Файлы' {
    It 'все .ps1 без синтаксических ошибок' {
        $bad = foreach ($f in $AllPs1) {
            $t = $null; $e = $null
            [void][System.Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$t, [ref]$e)
            if ($e.Count) { $f.Name + ': ' + $e[0].Message }
        }
        $bad | Should -BeNullOrEmpty
    }
    It 'все .ps1 в UTF-8 с BOM (иначе Windows PowerShell 5.1 ломает кириллицу)' {
        # menu.ps1 запускается через irm|iex: он без BOM и только из ASCII.
        @([System.IO.File]::ReadAllBytes((Join-Path $Root 'menu.ps1')) | Where-Object { $_ -gt 127 }).Count | Should -Be 0
        $bad = foreach ($f in @($AllPs1 | Where-Object { $_.Name -ne 'menu.ps1' })) {
            $b = [System.IO.File]::ReadAllBytes($f.FullName)
            if ($b.Length -lt 3 -or $b[0] -ne 0xEF -or $b[1] -ne 0xBB -or $b[2] -ne 0xBF) { $f.Name }
        }
        $bad | Should -BeNullOrEmpty
    }
    It 'XAML читается как XML' {
        foreach ($x in @(Get-ChildItem -LiteralPath (Join-Path $Root 'assets') -Filter '*.xaml')) { { [xml](Get-Content -LiteralPath $x.FullName -Raw) } | Should -Not -Throw }
    }
    It 'SHA256SUMS совпадает с файлами' {
        $map = Get-ManifestMap
        $map.Count | Should -BeGreaterThan 10
        $bad = foreach ($k in $map.Keys) {
            $p = Join-Path $Root $k
            if (-not (Test-Path -LiteralPath $p) -or (Get-RepoFileHash -Path $p) -ne $map[$k]) { $k }
        }
        $bad | Should -BeNullOrEmpty
    }
}

Describe 'Плагины' {
    It 'найдены' { $Plugins.Count | Should -BeGreaterThan 20 }
    It 'у каждого есть NAME, DESC и TAGS' {
        $bad = foreach ($p in $Plugins) {
            $h = Read-PluginHeader -Path $p.Path
            if (-not $h['NAME'] -or -not $h['DESC'] -or -not $h['TAGS']) { $p.Id }
        }
        $bad | Should -BeNullOrEmpty
    }
    It 'выражения CHECK разбираются' {
        $bad = foreach ($p in @($Plugins | Where-Object Check)) { try { [void][scriptblock]::Create($p.Check) } catch { $p.Id } }
        $bad | Should -BeNullOrEmpty
    }
    It 'пресеты только potato/office/game' {
        $bad = foreach ($p in $Plugins) { foreach ($x in $p.Presets) { if ($x -notin @('potato', 'office', 'game')) { $p.Id + ': ' + $x } } }
        $bad | Should -BeNullOrEmpty
    }
    It 'каждый откат ссылается на существующий раздел' {
        $cats = @($Plugins | Where-Object { -not $_.IsUndo } | ForEach-Object { $_.CatNum } | Select-Object -Unique)
        $bad = foreach ($u in @($Plugins | Where-Object { $_.IsUndo -and $_.UndoFor.Count })) { foreach ($c in $u.UndoFor) { if ($cats -notcontains $c) { $u.Id + ' -> ' + $c } } }
        $bad | Should -BeNullOrEmpty
    }
    It 'твик не предлагается там, где он мешает: домен, ноутбук, не та Windows' {
        $pc = @{ Laptop = $false; Managed = $false }
        Get-PluginBlockReason -Tags '2,nodomain,nolaptop' -Facts $pc -WindowsMajor 10 | Should -Be ''
        Get-PluginBlockReason -Tags '1,win11' -Facts $pc -WindowsMajor 10 | Should -Match 'Windows 11'
        Get-PluginBlockReason -Tags '2,nodomain' -Facts @{ Laptop = $false; Managed = $true } -WindowsMajor 11 | Should -Match 'организация'
        Get-PluginBlockReason -Tags '2,nolaptop' -Facts @{ Laptop = $true; Managed = $false } -WindowsMajor 11 | Should -Match 'ноутбук'
        Get-PluginBlockReason -Tags '1' -Facts @{ Laptop = $true; Managed = $true } -WindowsMajor 10 | Should -Be ''
    }
    It 'пресет «Офис» не удаляет почту, пресеты не отключают изоляцию ядра' {
        $mail = foreach ($p in @($Plugins | Where-Object { $_.Presets -contains 'office' })) { if ([System.IO.File]::ReadAllText($p.Path) -match 'OutlookForWindows|windowscommunicationsapps') { $p.Id } }
        $mail | Should -BeNullOrEmpty
        @($Plugins | Where-Object { $_.FileName -eq '16_no_vbs.ps1' })[0].Presets.Count | Should -Be 0
    }
    It 'пресет «Игровой» не вредит играм, а OneDrive не отключает ни один пресет' {
        # Чистка стирает кэш шейдеров, план питания мешает Ryzen X3D, остальное игре ничего не даёт.
        $harm = '01_clean_junk.ps1', '07_high_performance.ps1', '08_remove_xbox.ps1', '10_no_gamedvr.ps1', '11_remove_mail_media.ps1', '16_no_vbs.ps1'
        @($Plugins | Where-Object { $_.Presets -contains 'game' -and $harm -contains $_.FileName }).Count | Should -Be 0
        @($Plugins | Where-Object { $_.FileName -eq '02_no_onedrive.ps1' -and $_.Presets.Count -gt 0 }).Count | Should -Be 0
        @($Plugins | Where-Object { $_.Presets -contains 'office' -and $_.FileName -eq '11_no_wpbt.ps1' }).Count | Should -Be 0
    }
    It 'защита LSA: мешают только файлы, которые грузит lsass.exe' {
        $lsaPath = @($Plugins | Where-Object { $_.FileName -eq '09_lsa_protection.ps1' -and -not $_.IsUndo })[0].Path
        $ast = [System.Management.Automation.Language.Parser]::ParseFile($lsaPath, [ref]$null, [ref]$null)
        . ([scriptblock]::Create($ast.Find({ $args[0] -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $args[0].Name -eq 'Get-LsaBlockedFiles' }, $true).Extent.Text))
        $tpl = "<Event xmlns='http://schemas.microsoft.com/win/2004/08/events/event'><EventData><Data Name='FileNameBuffer'>\Device\V4\Windows\System32\{0}</Data><Data Name='ProcessNameBuffer'>\Device\V4\{1}</Data></EventData></Event>"
        $evs = @(($tpl -f 'card.dll', 'Windows\System32\lsass.exe'), ($tpl -f 'card.dll', 'Windows\System32\lsass.exe'), ($tpl -f 'nv.dll', 'Apps\browser.exe'))
        @(Get-LsaBlockedFiles $evs) | Should -Be 'card.dll'
        @(Get-LsaBlockedFiles @()).Count | Should -Be 0
    }
    It 'все плагины из поставки отмечены как доверенные' {
        @($Plugins | Where-Object { -not $_.Trusted }).Id | Should -BeNullOrEmpty
    }
}

Describe 'Страницы' {
    It 'у каждой страницы есть шапка и Build-Page_<id>' {
        $bad = foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path $Root 'pages') -Filter '*.ps1')) {
            $h = Read-PluginHeader -Path $f.FullName
            if (-not $h['PAGE'] -or -not $h['TITLE'] -or -not $h['ICON']) { $f.Name + ': нет шапки'; continue }
            $txt = Get-Content -LiteralPath $f.FullName -Raw
            if ($txt -notmatch ('function\s+Build-Page_' + [regex]::Escape($h['PAGE']) + '\b')) { $f.Name + ': нет Build-Page_' + $h['PAGE'] }
        }
        $bad | Should -BeNullOrEmpty
    }
}

Describe 'winget' {
    It 'разбирает таблицу upgrade с именами из нескольких слов' {
        $t = @"
Name                Id              Version    Available  Source
-------------------------------------------------------------------
Google Chrome       Google.Chrome   130.0.6723 131.0.6778 winget
7-Zip 23.01 (x64)   7zip.7zip       23.01      24.08      winget
"@
        $rows = @(ConvertFrom-WingetTable -Text $t)
        $rows.Count | Should -Be 2
        $rows[0][0] | Should -Be 'Google Chrome'
        $rows[1][1] | Should -Be '7zip.7zip'
        $rows[1][3] | Should -Be '24.08'
    }
}

Describe 'Файлы пользователей на другом диске' {
    It 'системный диск, флешка, сеть и не-NTFS не подходят' {
        (Get-DriveVerdict @{ IsSystem = $true; DriveType = 3; FileSystem = 'NTFS' }).Suitable | Should -BeFalse
        (Get-DriveVerdict @{ DriveType = 2; FileSystem = 'NTFS' }).Suitable | Should -BeFalse
        (Get-DriveVerdict @{ DriveType = 3; FileSystem = 'NTFS'; BusType = 'USB' }).Suitable | Should -BeFalse
        (Get-DriveVerdict @{ DriveType = 4; FileSystem = 'NTFS' }).Suitable | Should -BeFalse
        (Get-DriveVerdict @{ DriveType = 3; FileSystem = 'exFAT' }).Suitable | Should -BeFalse
        (Get-DriveVerdict @{ DriveType = 3; FileSystem = 'NTFS'; BusType = 'SATA' }).Suitable | Should -BeTrue
    }
    It 'лучший диск: отдельный физический важнее свободного места, с запасом 2 ГБ' {
        $d = @(
            @{ Letter = 'D'; Suitable = $true; SameDiskAsSystem = $true; Free = 400GB }
            @{ Letter = 'E'; Suitable = $true; SameDiskAsSystem = $false; Free = 200GB }
            @{ Letter = 'F'; Suitable = $true; SameDiskAsSystem = $false; Free = 100GB }
            @{ Letter = 'G'; Suitable = $false; Free = 900GB }
        )
        Select-BestProfileDrive -Drives $d -NeedBytes 10GB | Should -Be 'E'
        Select-BestProfileDrive -Drives $d -NeedBytes 199GB | Should -Be 'D'
        Select-BestProfileDrive -Drives $d -NeedBytes 1000GB | Should -BeNullOrEmpty
    }
    It 'свободное имя: «Имя.2» для папки и пометка для файла' {
        $taken = @('C:\Users\Bob', 'C:\Users\Bob.2', 'C:\x\a.txt', 'C:\x\a (со старой Windows).txt')
        $ex = { param($p) $taken -contains $p }
        Get-UniquePath -Path 'C:\Users\Bob' -Exists $ex | Should -Be 'C:\Users\Bob.3'
        Get-UniquePath -Path 'C:\Users\Ann' -Exists $ex | Should -Be 'C:\Users\Ann'
        Get-UniquePath -Path 'C:\x\a.txt' -Suffix '(со старой Windows)' -Exists $ex | Should -Be 'C:\x\a (со старой Windows 2).txt'
    }
    It 'закладки Chromium считаются и выгружаются в HTML с экранированием' {
        $f = Join-Path $TestDrive 'Bookmarks'
        [System.IO.File]::WriteAllText($f, '{"roots":{"bookmark_bar":{"type":"folder","children":[{"type":"url","name":"A & B","url":"https://a.com/?x=1&y=2","date_added":"13300000000000000"},{"type":"folder","name":"F","children":[{"type":"url","name":"<c>","url":"https://c"}]}]},"other":{"type":"folder","children":[]}}}')
        $o = Read-JsonFast $f
        Get-BookmarkCount $o | Should -Be 2
        $html = ConvertTo-BookmarksHtml -Data $o -Title 'T'
        $html | Should -Match 'NETSCAPE-Bookmark-file-1'
        $html | Should -Match ([regex]::Escape('HREF="https://a.com/?x=1&amp;y=2" ADD_DATE="1655526400">A &amp; B</A>'))
        $html | Should -Match '&lt;c&gt;'
    }
    It 'скрипт переноса при загрузке самодостаточный и разбирается' {
        $txt = New-ProfileMoveBootScript -Sid 'S-1-5-21-1-2-3-1001' -Drive 'D' -Dir $TestDrive
        $t = $null; $e = $null
        [void][System.Management.Automation.Language.Parser]::ParseInput($txt, [ref]$t, [ref]$e)
        $e.Count | Should -Be 0
        foreach ($fn in @('Move-UserProfile', 'Invoke-ProcessLive', 'Copy-ProfileJunctions', 'Add-History')) { $txt | Should -Match ('function ' + $fn + ' \{') }
    }
    It 'скрипт переноса при загрузке снимает задержку входа и перезагружает, только когда задачи уже нет' {
        $txt = New-ProfileMoveBootScript -Sid 'S-1-5-21-1-2-3-1001' -Drive 'D' -Dir $TestDrive
        $txt | Should -Match 'function Clear-LoginHold \{'
        $tail = $txt.Substring($txt.IndexOf('$r = $null'))
        $tail.IndexOf('Unregister-ScheduledTask') | Should -BeLessThan $tail.IndexOf('Clear-LoginHold')
        $tail.IndexOf('Clear-LoginHold') | Should -BeLessThan $tail.IndexOf('shutdown.exe')
        $tail | Should -Match 'if \(\$gone -and \$held -and -not \$busy\)'
    }
    It 'задержка входа: сообщение ставится, прежние значения возвращаются, чужое сообщение не трогаем' {
        $regKey = 'HKCU:\Software\PotatoPC-test-' + [guid]::NewGuid().ToString('N')
        $stFile = Join-Path $TestDrive 'hold.json'
        New-Item -Path $regKey -Force | Out-Null
        try {
            Set-ItemProperty -LiteralPath $regKey -Name 'legalnoticecaption' -Value 'Фирма'
            Set-LoginHold -Key $regKey -StateFile $stFile
            Set-LoginHold -Key $regKey -StateFile $stFile
            (Get-ItemProperty -LiteralPath $regKey).legalnoticecaption | Should -Match 'PotatoPC'
            (Get-ItemProperty -LiteralPath $regKey).legalnoticetext | Should -Match 'перезагрузится'
            Clear-LoginHold -Key $regKey -StateFile $stFile | Should -Be $true
            (Get-ItemProperty -LiteralPath $regKey).legalnoticecaption | Should -Be 'Фирма'
            ((Get-Item -LiteralPath $regKey).GetValueNames() -contains 'legalnoticetext') | Should -Be $false
            Clear-LoginHold -Key $regKey -StateFile $stFile | Should -Be $false
            Set-LoginHold -Key $regKey -StateFile $stFile
            Set-ItemProperty -LiteralPath $regKey -Name 'legalnoticecaption' -Value 'Новое'
            Clear-LoginHold -Key $regKey -StateFile $stFile | Should -Be $true
            (Get-ItemProperty -LiteralPath $regKey).legalnoticecaption | Should -Be 'Новое'
        } finally { Remove-Item -LiteralPath $regKey -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'в скрипт переноса при загрузке попали все функции, которые он вызывает' {
        $txt = New-ProfileMoveBootScript -Sid 'S-1-5-21-1-2-3-1001' -Drive 'D' -Dir $TestDrive
        $t = $null; $e = $null
        $ast = [System.Management.Automation.Language.Parser]::ParseInput($txt, [ref]$t, [ref]$e)
        $have = @($ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true) | ForEach-Object { $_.Name })
        $ours = @()
        foreach ($f in @(Get-ChildItem -LiteralPath $CoreDir -Filter '*.ps1')) {
            $a = [System.Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$t, [ref]$e)
            $ours += @($a.FindAll({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true) | ForEach-Object { $_.Name })
        }
        $calls = @($ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.CommandAst] }, $true) | ForEach-Object { $_.GetCommandName() } | Where-Object { $_ } | Select-Object -Unique)
        (@($calls | Where-Object { $ours -contains $_ -and $have -notcontains $_ }) -join ', ') | Should -Be ''
    }
    It 'старая папка профиля становится копией .old, на её месте ссылка; откат возвращает всё назад' {
        Mock Get-ProfileStatePath { Join-Path $TestDrive 'profiles.json' }
        $old = Join-Path $TestDrive 'Users\Имя'; $new = Join-Path $TestDrive 'D\Имя'
        New-Item -ItemType Directory -Path $old, $new -Force | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $old 'a.txt'), 'старый'); [System.IO.File]::WriteAllText((Join-Path $new 'a.txt'), 'новый')
        $kept = Switch-OldProfileToLink -Old $old -New $new
        $kept | Should -Be ($old + '.old')
        Test-FolderLink $old | Should -Be $true
        [System.IO.File]::ReadAllText((Join-Path $old 'a.txt')) | Should -Be 'новый'
        $file = Join-Path $TestDrive 'profile.json'
        [System.IO.File]::WriteAllText($file, (@{ Sid = 'S-1'; Old = $old; Kept = $kept; New = $new } | ConvertTo-Json))
        Undo-ProfileMove -File $file | Should -Be $true
        Test-FolderLink $old | Should -Be $false
        [System.IO.File]::ReadAllText((Join-Path $old 'a.txt')) | Should -Be 'старый'
        [System.IO.File]::ReadAllText((Join-Path $new 'a.txt')) | Should -Be 'новый'
    }
    It 'движок не опирается на переменные $script: (в фоновом потоке их нет)' {
        $txt = Get-Content -LiteralPath (Join-Path $CoreDir 'Profiles.ps1') -Raw -Encoding UTF8
        $txt | Should -Not -Match '\$script:'
    }
}

Describe 'Очистка' {
    BeforeAll {
        . (Join-Path $Root 'cleaner\CleanGuard.ps1')
        $script:Rules = Get-Content -LiteralPath (Join-Path $Root 'cleaner\rules.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    }
    It 'rules.json: у каждого пункта имя, описание и что чистить' {
        $bad = foreach ($g in $Rules.Groups) { foreach ($i in $g.Items) {
            if (-not $i.Name -or -not $i.Desc) { [string]$g.Name + '/' + [string]$i.Name }
            elseif (-not $i.Action -and -not $i.Special -and @($i.Paths).Count -eq 0) { $i.Name }
        } }
        $bad | Should -BeNullOrEmpty
    }
    It 'rules.json: имена уникальны, переменные в путях известные, маска не пустая' {
        $ids = foreach ($g in $Rules.Groups) { foreach ($i in $g.Items) { [string]$g.Name + '/' + [string]$i.Name } }
        @($ids | Group-Object | Where-Object Count -gt 1) | Should -BeNullOrEmpty
        $bad = foreach ($g in $Rules.Groups) { foreach ($i in $g.Items) { foreach ($p in @($i.Paths)) {
            if (-not $p) { continue }
            $sp = Split-CleanSpec $p
            if ((Expand-CleanEnv $sp.Path) -match '\$\{') { $p }
            if ($sp.Tail -and -not $sp.Mask) { $p }
            if ($sp.Path -notmatch '^\$\{') { $p }
        } } }
        $bad | Should -BeNullOrEmpty
    }
    It 'маска: только подходящие файлы, без RECURSE - только верхний уровень, папки остаются' {
        $d = Join-Path $TestDrive 'app'
        New-Item -ItemType Directory -Path (Join-Path $d 'logs\old') -Force | Out-Null
        foreach ($f in @('a.log', 'keep.json', 'logs\b.log', 'logs\old\c.log', 'logs\keep.db')) { [System.IO.File]::WriteAllText((Join-Path $d $f), 'xxxx') }
        $res = @(Resolve-CleanPaths -Paths @(($d + '|*.log')))
        $res.Count | Should -Be 1
        Measure-CleanPaths -Resolved $res | Should -Be 4
        Clear-CleanPaths -Resolved $res | Should -Be 0
        Test-Path (Join-Path $d 'a.log') | Should -BeFalse
        Test-Path (Join-Path $d 'keep.json') | Should -BeTrue
        Test-Path (Join-Path $d 'logs\b.log') | Should -BeTrue

        $res = @(Resolve-CleanPaths -Paths @(($d + '|*.log;*.db|RECURSE')))
        Measure-CleanPaths -Resolved $res | Should -Be 12
        Clear-CleanPaths -Resolved $res | Should -Be 0
        Test-Path (Join-Path $d 'logs\old\c.log') | Should -BeFalse
        Test-Path (Join-Path $d 'logs\keep.db') | Should -BeFalse
        Test-Path (Join-Path $d 'logs\old') | Should -BeTrue
        Test-Path (Join-Path $d 'keep.json') | Should -BeTrue
    }
    It 'маска правила (поле Mask) и шаблон * в пути' {
        foreach ($n in @('x1', 'x2')) {
            New-Item -ItemType Directory -Path (Join-Path $TestDrive "m\$n\Logs") -Force | Out-Null
            [System.IO.File]::WriteAllText((Join-Path $TestDrive "m\$n\Logs\a.txt"), 'xx')
            [System.IO.File]::WriteAllText((Join-Path $TestDrive "m\$n\Logs\a.log"), 'xx')
        }
        $res = @(Resolve-CleanPaths -Paths @((Join-Path $TestDrive 'm\*\Logs')))
        $res.Count | Should -Be 2
        Measure-CleanPaths -Resolved $res -Mask '*.log' | Should -Be 4
        Clear-CleanPaths -Resolved $res -Mask '*.log' | Should -Be 0
        @(Get-ChildItem -Path (Join-Path $TestDrive 'm') -Recurse -File).Name | Should -Be @('a.txt', 'a.txt')
    }
    It 'маска не обходит защиту: Документы пользователя не трогаются' {
        $docs = Join-Path $env:USERPROFILE 'Documents'
        Test-CleanProtectedPath -Path (Join-Path $docs 'x.log') | Should -BeTrue
        Measure-CleanPaths -Resolved @(($docs + '|*.log')) | Should -Be 0
    }
}

Describe 'Открытые программы, WMI, Discord и одинаковые файлы' {
    BeforeAll {
        . (Join-Path $Root 'pages\30_clean.ps1')
        . (Join-Path $Root 'pages\35_registry.ps1')
    }
    It 'rules.json: папка встроенного браузера не чистится целиком - там вход в аккаунт' {
        $j = Get-Content -LiteralPath (Join-Path $Root 'cleaner\rules.json') -Raw -Encoding UTF8 | ConvertFrom-Json
        $bad = foreach ($g in $j.Groups) { foreach ($i in $g.Items) { foreach ($p in @($i.Paths)) { if ($p -match '(?i)/(webcache[^/]*|BrowserCache|Spotify/Browser)$') { $p } } } }
        $bad | Should -BeNullOrEmpty
    }
    It 'общие папки не считаются папкой программы' {
        foreach ($d in @('C:\', $env:ProgramFiles, $env:LOCALAPPDATA, $env:APPDATA, (Split-Path $env:USERPROFILE -Parent), (Join-Path $env:WINDIR 'System32'))) { Test-ProgramFolder $d | Should -BeFalse }
        Test-ProgramFolder (Join-Path $env:ProgramFiles 'VideoLAN\VLC') | Should -BeTrue
    }
    It 'Discord: заводской файл, дополнение и чужой код' {
        Get-DiscordState "module.exports = require('./core.asar');" | Should -Be 'clean'
        Get-DiscordState "require('C:/x/betterdiscord.asar');module.exports = require('./core.asar');" | Should -Be 'mod'
        Get-DiscordState "module.exports = require('./core.asar');fetch('https://discord.com/api/webhooks/1')" | Should -Be 'bad'
    }
    It 'одинаковые файлы: сравнивается содержимое, жёсткая ссылка - не копия' {
        Initialize-PotatoDup | Should -BeTrue
        $dd = Join-Path $TestDrive 'dup'
        New-Item -ItemType Directory -Path (Join-Path $dd 's') -Force | Out-Null
        $bytes = New-Object byte[] 2MB
        (New-Object Random 1).NextBytes($bytes)
        [System.IO.File]::WriteAllBytes((Join-Path $dd '1.bin'), $bytes)
        [System.IO.File]::WriteAllBytes((Join-Path $dd 's\2.bin'), $bytes)
        New-Item -ItemType HardLink -Path (Join-Path $dd 'hard.bin') -Value (Join-Path $dd '1.bin') | Out-Null
        $bytes[1000000] = $bytes[1000000] -bxor 1
        [System.IO.File]::WriteAllBytes((Join-Path $dd 'other.bin'), $bytes)
        $found = [PotatoDup]::Scan(@($dd), 1MB)
        $found.Count | Should -Be 1
        $found[0].Files.Count | Should -Be 2
    }
}

Describe 'Исправленные ошибки' {
    BeforeAll {
        . (Join-Path $CoreDir 'System.ps1')
        foreach ($p in @('70_protect.ps1', '80_service.ps1', '85_repair.ps1', '35_registry.ps1')) { . (Join-Path $Root ('pages\' + $p)) }
    }
    It 'winget: единственное обновление не теряется' {
        Mock Invoke-Winget { @{ Missing = $false; Output = "Name     Id           Version Available Source`n------------------------------------------`nMy App   Vendor.App   1.0     2.0       winget" } }
        $r = Get-WingetUpgrades
        $r.Count | Should -Be 1
        $r[0].Id | Should -Be 'Vendor.App'
        @(Search-Winget -Query 'x')[0].Count | Should -Be 1
    }
    It 'диагностика: без устройств с ошибкой список пуст, а не из одного пустого' {
        Mock Get-CimInstance { }
        @(Get-ProblemDevices | Where-Object { $_.Class -ne 'MEDIA' }).Count | Should -Be 0
    }
    It 'откат реестра возвращает все задачи, а не только единственную' {
        $d = Join-Path $TestDrive 'reg'; New-Item -ItemType Directory -Path $d | Out-Null
        foreach ($i in 1, 2) { [System.IO.File]::WriteAllText((Join-Path $d "task-$i.xml"), '<Task/>', [System.Text.Encoding]::Unicode) }
        ConvertTo-Json -InputObject @(@{ Path = '\'; Name = 'a'; File = 'task-1.xml' }, @{ Path = '\'; Name = 'b'; File = 'task-2.xml' }) | Set-Content -LiteralPath (Join-Path $d 'tasks.json') -Encoding UTF8
        Mock Register-ScheduledTask { }
        Mock Add-History { }
        Restore-RegistryBackup -Folder $d | Should -BeTrue
        Should -Invoke Register-ScheduledTask -Times 2 -Exactly
    }
    It 'откаченный твик не считается применённым, повторно применённый - считается' {
        $p = @($Plugins | Where-Object { $_.UndoId })[0]
        $on = @{ Kind = 'plugin'; Result = 'ok'; Ref = $p.Id; Time = '1' }; $off = @{ Kind = 'plugin'; Result = 'ok'; Ref = $p.UndoId; Time = '2' }
        Mock Get-History { @($off, $on) }
        (Get-LastApplied).ContainsKey($p.Id) | Should -BeFalse
        Mock Get-History { @($on, $off) }
        (Get-LastApplied).ContainsKey($p.Id) | Should -BeTrue
    }
    It 'программа, которая печатает без остановки, останавливается по времени' {
        $r = Invoke-ProcessLive -FilePath (Join-Path $env:WINDIR 'System32\cmd.exe') -Arguments '/c for /l %i in () do @echo x' -TimeoutSec 5 -Quiet
        $r.TimedOut | Should -BeTrue
    }
    It 'после «Остановить» обычная команда прерывается, а уборка (-NoCancel) доводится до конца' {
        $Job = @{ Cancel = $true; ChildPid = 0 }
        $cmd = Join-Path $env:WINDIR 'System32\cmd.exe'
        (Invoke-ProcessLive -FilePath $cmd -Arguments '/c ping -n 3 127.0.0.1' -Quiet).Cancelled | Should -BeTrue
        $r = Invoke-ProcessLive -FilePath $cmd -Arguments '/c ping -n 2 127.0.0.1' -Quiet -NoCancel
        $r.Cancelled | Should -BeFalse
        $r.Code | Should -Be 0
    }
    It 'возврат файлов: одноимённые разные файлы не теряются, одинаковые не двоятся, занятый файл считается' {
        $a = Join-Path $TestDrive 'old'; $b = Join-Path $TestDrive 'new'
        foreach ($x in $a, $b) { New-Item -ItemType Directory -Path $x -Force | Out-Null }
        [System.IO.File]::WriteAllText("$a\diff.txt", 'старый'); [System.IO.File]::WriteAllText("$b\diff.txt", 'новый файл')
        [System.IO.File]::WriteAllText("$a\same.txt", 'x'); Copy-Item "$a\same.txt" "$b\same.txt"
        [System.IO.File]::WriteAllText("$a\busy.txt", 'x')
        $fs = [System.IO.File]::Open("$a\busy.txt", 'Open', 'Read', 'None')
        try { Move-MergeDirectory -Src $a -Dst $b | Should -Be 1 } finally { $fs.Close() }
        [System.IO.File]::ReadAllText("$b\diff.txt") | Should -Be 'новый файл'
        [System.IO.File]::ReadAllText("$b\diff (со старой Windows).txt") | Should -Be 'старый'
        @(Get-ChildItem $b -Filter 'same*').Count | Should -Be 1
        Test-Path "$a\busy.txt" | Should -BeTrue
    }
    It 'возврат файлов копированием ничего не убирает из старой папки' {
        $a = Join-Path $TestDrive 'c1'; $b = Join-Path $TestDrive 'c2'
        New-Item -ItemType Directory -Path "$a\sub" -Force | Out-Null
        [System.IO.File]::WriteAllText("$a\sub\f.txt", 'x')
        Move-MergeDirectory -Src $a -Dst $b -Copy | Should -Be 0
        Test-Path "$a\sub\f.txt" | Should -BeTrue
        Test-Path "$b\sub\f.txt" | Should -BeTrue
    }
    It 'SMART: два диска одной марки не путаются' {
        . (Join-Path $Root 'pages\90_test.ps1')
        $k = @('SCSI\Disk&Ven_Samsung&Prod_SSD_860_EVO_500G\1_0', 'SCSI\Disk&Ven_Samsung&Prod_SSD_870_QVO_1TB\2_0')
        Find-SmartKey -Name 'Samsung SSD 870 QVO 1TB' -Keys $k | Should -Be $k[1]
        Find-SmartKey -Name 'Samsung SSD 860 EVO 500GB' -Keys $k | Should -Be $k[0]
        Find-SmartKey -Name 'WDC WD10EZEX' -Keys $k | Should -Be ''
    }
    It 'дерево диска: папку, внутри которой лежит профиль, удалить нельзя' {
        . (Join-Path $Root 'pages\30_clean.ps1')
        $DataRoot = Join-Path $TestDrive 'data'
        $up = $env:USERPROFILE
        try {
            $env:USERPROFILE = 'Q:\Люди\Аня'
            Test-SpaceDeleteBlocked -Node @{ Path = 'Q:\Люди'; Name = 'Люди'; IsDir = $true } | Should -Not -BeNullOrEmpty
            Test-SpaceDeleteBlocked -Node @{ Path = 'Q:\Users'; Name = 'Users'; IsDir = $true } | Should -Not -BeNullOrEmpty
            Test-SpaceDeleteBlocked -Node @{ Path = 'Q:\Игры'; Name = 'Игры'; IsDir = $true } | Should -BeNullOrEmpty
        } finally { $env:USERPROFILE = $up }
    }
    It 'внешний вид: значение, которое не удалилось, - ошибка, а отсутствующее - нет' {
        . (Join-Path $Root 'pages\25_look.ps1')
        $regKey = 'HKCU:\Software\PotatoPC-test-' + [guid]::NewGuid().ToString('N')
        New-Item -Path $regKey | Out-Null
        try {
            New-ItemProperty -LiteralPath $regKey -Name 'a' -Value 1 | Out-Null
            Remove-LookValue -Path $regKey -Name 'a'
            @((Get-Item -LiteralPath $regKey).GetValueNames()).Count | Should -Be 0
            { Remove-LookValue -Path $regKey -Name 'a' } | Should -Not -Throw
            New-ItemProperty -LiteralPath $regKey -Name 'a' -Value 1 | Out-Null
            Mock Remove-ItemProperty { throw 'нет доступа' }
            { Remove-LookValue -Path $regKey -Name 'a' } | Should -Throw
        } finally { Remove-Item -LiteralPath $regKey -Recurse -Force }
    }
    It 'одна функция не объявлена в двух файлах core и pages' {
        $names = foreach ($f in @(Get-ChildItem -Path (Join-Path $Root 'core'), (Join-Path $Root 'pages') -Filter '*.ps1')) { foreach ($m in [regex]::Matches([System.IO.File]::ReadAllText($f.FullName), '(?m)^function ([\w-]+)')) { $m.Groups[1].Value } }
        @($names | Group-Object | Where-Object { $_.Count -gt 1 } | ForEach-Object { $_.Name }) | Should -BeNullOrEmpty
    }
}

Describe 'Каталог программ и GitHub' {
    It 'у каждой программы есть имя, Id, описание и сайт, Id не повторяются' {
        $apps = @((Get-AppCatalog).Categories.Values | ForEach-Object { $_ })
        $apps.Count | Should -BeGreaterThan 100
        @($apps | Where-Object { -not $_.Name -or -not $_.Id -or -not $_.Desc -or -not $_.Site }).Count | Should -Be 0
        @($apps | Group-Object { $_.Id } | Where-Object { $_.Count -gt 1 }).Count | Should -Be 0
        @($apps | Where-Object { $_.Id -like 'gh:*' -and (ConvertTo-GitHubRepo $_.Id) -ne $_.Repo }).Count | Should -Be 0
    }
    It '«Избранное автора» ссылается только на программы каталога' {
        $cat = Get-AppCatalog
        $ids = @($cat.Categories.Values | ForEach-Object { $_ } | ForEach-Object { $_.Id })
        @($cat.Favorites | Where-Object { $ids -notcontains $_ }).Count | Should -Be 0
    }
    It 'находит установленную программу по имени из Windows' {
        . (Join-Path $Root 'pages\52_uninstall.ps1')
        Mock Get-InstalledPrograms { @(@{ Name = 'Prism Launcher'; Version = '9.0' }, @{ Name = 'Prism'; Version = '1.4.4' }) }
        (Get-GitHubInstalled -Apps @(@{ Id = 'gh:a/b'; Name = 'Prism Download Manager'; InstName = 'Prism' }))['gh:a/b'] | Should -Be '1.4.4'
    }
    It 'разбирает ссылки на проект' {
        ConvertTo-GitHubRepo 'https://github.com/PrismLauncher/PrismLauncher/releases' | Should -Be 'PrismLauncher/PrismLauncher'
        ConvertTo-GitHubRepo 'gh:rustdesk/rustdesk' | Should -Be 'rustdesk/rustdesk'
        ConvertTo-GitHubRepo 'https://evil.com/a/b' | Should -Be ''
        ConvertTo-GitHubRepo 'a/../b' | Should -Be ''
    }
    It 'выбирает установщик под этот ПК' {
        $as = @('app-1.0-aarch64.msi', 'app-1.0-x86-sciter.exe', 'app-1.0-x86_64.exe', 'app-1.0-x86_64.msi', 'app-linux.exe', 'app-portable-x64.exe') | ForEach-Object { [pscustomobject]@{ name = $_ } }
        (Select-GitHubAsset -Assets $as -Arch x64).name | Should -Be 'app-1.0-x86_64.msi'
        (Select-GitHubAsset -Assets $as -Arch x86).name | Should -Be 'app-1.0-x86-sciter.exe'
        (Select-GitHubAsset -Assets $as -Arch arm64).name | Should -Be 'app-1.0-aarch64.msi'
        Select-GitHubAsset -Assets @([pscustomobject]@{ name = 'app.AppImage' }) | Should -BeNullOrEmpty
    }
    It 'узнаёт тип установщика' {
        $file = Join-Path $env:TEMP ('potato-kind-' + [guid]::NewGuid().ToString('N') + '.exe')
        try {
            foreach ($case in @(@('xx Nullsoft.NSIS.exehead', 'nsis'), @('xx Inno Setup', 'inno'), @('xx .wixburn', 'burn'), @('MZ simple', ''))) {
                [System.IO.File]::WriteAllText($file, $case[0])
                Get-InstallerKind -Path $file | Should -Be $case[1]
            }
        } finally { Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue }
    }
    It 'не ставит файл с чужой контрольной суммой' {
        Mock Save-GitHubAsset { [System.IO.File]::WriteAllText($Path, 'bad') }
        Mock Invoke-ProcessLive { throw 'не должен запускаться' }
        Mock Add-History {}
        $relx = @{ Repo = 'a/b'; Tag = 'v1'; Date = ''; Asset = @{ Name = 'b-setup.exe'; Url = 'https://github.com/a/b/releases/download/v1/b-setup.exe'; Size = 3; Sha256 = ('0' * 64) } }
        $res1 = Install-GitHubApp -Repo 'a/b' -Release $relx
        $res1.Ok | Should -Be $false
        $res1.Why | Should -Match 'сумма'
        $relx.Asset.Sha256 = ''
        (Install-GitHubApp -Repo 'a/b' -Release $relx).Why | Should -Match 'не указал'
    }
    It 'находит главный exe программы без установщика' {
        $fl = @(@{ Name = 'Updater.exe'; Length = 900 }, @{ Name = 'AyuGram.exe'; Length = 500 }, @{ Name = 'big.exe'; Length = 800 }) | ForEach-Object { [pscustomobject]$_ }
        (Select-PortableExe -Files $fl -Name 'AyuGram').Name | Should -Be 'AyuGram.exe'
        (Select-PortableExe -Files $fl -Name 'Другое').Name | Should -Be 'big.exe'
    }
}

Describe 'Разделы меню: рабочие ПК и ложные срабатывания' {
    BeforeAll {
        . (Join-Path $CoreDir 'System.ps1')
        . (Join-Path $Root 'cleaner\CleanGuard.ps1')
        foreach ($p in @('35_registry.ps1', '52_uninstall.ps1', '57_network.ps1', '70_protect.ps1', '85_repair.ps1')) { . (Join-Path $Root ('pages\' + $p)) }
        function New-FakeApp($Name, $Key, $Loc) { @{ Name = $Name; KeyPath = $Key; Location = $Loc; Uninstall = ''; Msi = ''; Publisher = ''; Broken = $false } }
    }
    It 'отличает WSUS организации от пустышки «оптимизатора»' {
        foreach ($u in @('http://wsus:8530', 'https://wsus.firma.local:8531', 'http://10.0.0.5:8530')) { Test-CompanyUpdateHost $u | Should -Be $true }
        foreach ($u in @('', ' ', 'http://localhost', 'http://127.0.0.1', 'http://0.0.0.0', 'https://DoNotUpdateWindows10.com/')) { Test-CompanyUpdateHost $u | Should -Be $false }
    }
    It 'не считает политики обновлений организации поломкой' {
        $wu = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
        $script:PcFacts = @{ Laptop = $false; Managed = $true; Domain = $true }
        try {
            @(Get-WuPolicyBlocks | Where-Object { $_.Key.StartsWith($wu) }).Count | Should -Be 0
            @(Get-WuPolicyBlocks).Count | Should -Be 4
            $script:PcFacts = @{ Laptop = $false; Managed = $false; Domain = $false }
            @(Get-WuPolicyBlocks | Where-Object { $_.Name -eq 'WUServer' }).Count | Should -Be 1
        } finally { $script:PcFacts = $null }
    }
    It 'угроза обезврежена только когда Защитник справился' {
        foreach ($i in @(2, 3, 4, 6)) { (Get-ThreatStatus $i).Color | Should -Be 'ok' }
        foreach ($i in @(0, 1, 102, 103, 104, 105, 107)) { (Get-ThreatStatus $i).Color | Should -Be 'bad' }
        (Get-ThreatStatus 5).Color | Should -Be 'warn'
    }
    It 'находит деинсталлятор, записанный без пути' {
        Resolve-UninstallExe 'rundll32.exe' | Should -Match 'rundll32\.exe$'
        Resolve-UninstallExe 'MsiExec' | Should -Match 'msiexec\.exe$'
        Resolve-UninstallExe 'C:\Windows\net-takogo.exe' | Should -Be ''
        Resolve-UninstallExe 'net-takogo-fayla.exe' | Should -Be ''
        Resolve-UninstallExe 'hosts' (Join-Path $env:WINDIR 'System32\drivers\etc') | Should -Match 'hosts$'
    }
    It 'не принимает живую программу за остатки удалённой' {
        $dir = Join-Path $env:LOCALAPPDATA ('PotatoTestApp' + [guid]::NewGuid().ToString('N').Substring(0, 8))
        New-Item -ItemType Directory -Path $dir | Out-Null
        try {
            $app = Split-Path $dir -Leaf
            $gone = New-FakeApp ($app + ' 1.0 (x86)') 'HKCU:\Software\net-takogo-klyucha' ''
            $script:FakeApps = @()
            function Get-InstalledPrograms { param([switch]$WithIcons, [switch]$All) return $script:FakeApps }
            @(Find-ProgramLeftovers -P $gone | Where-Object { $_.Path -eq $dir -and $_.Checked }).Count | Should -Be 1
            $script:FakeApps = @((New-FakeApp ($app + ' 2.0 (x64)') 'k2' ''))
            @(Find-ProgramLeftovers -P $gone | Where-Object { $_.Checked }).Count | Should -Be 0
            $script:FakeApps = @((New-FakeApp 'Другая программа' 'k3' (Join-Path $dir 'bin')))
            @(Find-ProgramLeftovers -P $gone | Where-Object { $_.Path -eq $dir }).Count | Should -Be 0
        } finally { Remove-Item -LiteralPath $dir -Force }
    }
    It 'считает все удалённые файлы, а не первые 200' {
        Reset-CleanRemovedReport
        1..350 | ForEach-Object { Add-CleanRemovedRecord -Path ('x' + $_) -Bytes 2 }
        $r = Get-CleanRemovedReport
        $r.Count | Should -Be 350
        $r.Bytes | Should -Be 700
        @($r.Items).Count | Should -Be 200
    }
    It 'блокировка рекламы в hosts - не вирус, а блокировка сайта - подозрительно' {
        foreach ($h in @('ads.google.com', 'www.googleadservices.com', 'pagead2.googlesyndication.com', 'google-analytics.com', 'mc.yandex.ru', 'telemetry.microsoft.com')) { Test-AdHost $h | Should -Be $true }
        foreach ($h in @('google.com', 'www.google.com', 'update.microsoft.com', 'privatbank.ua', 'kaspersky.com', 'mail.ru', 'accounts.google.com', 'yandex.ru')) { Test-AdHost $h | Should -Be $false }
    }
    It 'не проверяет чужие задачи с личными путями' {
        Test-TaskOfOtherUser '%LOCALAPPDATA%\Microsoft\OneDrive\x.exe' 'S-1-5-21-1-2-3-1001' | Should -Be $true
        Test-TaskOfOtherUser '%LOCALAPPDATA%\Microsoft\OneDrive\x.exe' ([string][System.Security.Principal.WindowsIdentity]::GetCurrent().User) | Should -Be $false
        Test-TaskOfOtherUser '%ProgramFiles%\x\x.exe' 'S-1-5-18' | Should -Be $false
    }
    It 'находит в твике Edge свои политики' {
        $own = Get-OwnEdgePolicies
        $own.Count | Should -Be 16
        $own['ConfigureDoNotTrack'] | Should -Be 1
    }
    It 'программы удалённой помощи не советует выключать' {
        $l = Get-StartupLists
        @($l.Recommend | Where-Object { $_ -match 'anydesk|teamviewer|rustdesk' }).Count | Should -Be 0
    }
}
