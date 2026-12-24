# PotatoPC v7 - программы прямо из релизов GitHub: то, чего нет в winget.
#
# Id таких программ - «gh:владелец/проект». Берём последний релиз через официальный API GitHub,
# сверяем SHA-256 файла с суммой, которую указал сам GitHub, и ставим тихо, если установщик это умеет.

function ConvertTo-GitHubRepo {
    # «gh:owner/repo», ссылка на GitHub или «owner/repo» -> «owner/repo». Не похоже - пустая строка.
    param([string]$Text)
    $t = ([string]$Text).Trim() -replace '^gh:', '' -replace '^(https?://)?(www\.)?github\.com/', ''
    if ($t -match '^([A-Za-z0-9](?:[A-Za-z0-9-]{0,38}))/([A-Za-z0-9._-]{1,100})(?:[/?#].*)?$') {
        $o = $Matches[1]; $r = $Matches[2] -replace '\.git$', ''
        if ($r -and $r -ne '.' -and $r -ne '..') { return ($o + '/' + $r) }
    }
    return ''
}

function Invoke-GitHubApi {
    # Запрос к api.github.com. Ошибки - понятным текстом.
    param([string]$Path)
    try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch {}
    $wc = New-Object System.Net.WebClient
    try {
        $wc.Encoding = [System.Text.Encoding]::UTF8
        $wc.Headers.Add('User-Agent', 'PotatoPC')
        $wc.Headers.Add('Accept', 'application/vnd.github+json')
        return ($wc.DownloadString('https://api.github.com/' + $Path) | ConvertFrom-Json)
    } catch {
        $code = 0
        $ex = $_.Exception
        while ($ex) { if ($ex -is [System.Net.WebException] -and $ex.Response) { try { $code = [int]$ex.Response.StatusCode } catch {}; break }; $ex = $ex.InnerException }
        if ($code -eq 404) { throw 'на GitHub не нашлось' }
        if ($code -eq 403 -or $code -eq 429) { throw 'GitHub просит подождать: слишком много запросов. Повторите позже (обычно хватает минуты, самое большее - час)' }
        throw 'нет связи с GitHub; проверьте интернет'
    } finally { $wc.Dispose() }
}

function Search-GitHub {
    # Фон. Проекты GitHub по названию и описанию, самые популярные сверху.
    param([string]$Query)
    $items = @()
    $repo = if ($Query -match '/') { ConvertTo-GitHubRepo $Query } else { '' }
    if ($repo) { $items = @(Invoke-GitHubApi ('repos/' + $repo)) }
    else {
        $q = ($Query -replace '[":]', ' ').Trim()
        $r = Invoke-GitHubApi ('search/repositories?q=' + [uri]::EscapeDataString($q + ' in:name,description archived:false') + '&per_page=10')
        $items = @($r.items)
    }
    $out = @()
    foreach ($i in $items) {
        if (-not $i -or -not $i.full_name) { continue }
        $out += @{ Repo = [string]$i.full_name; Name = [string]$i.name; Desc = [string]$i.description; Stars = [int]$i.stargazers_count }
    }
    return $out
}

function Select-GitHubAsset {
    # Какой файл релиза ставить на этот ПК. Нет подходящего установщика - $null.
    param([object[]]$Assets, [ValidateSet('x64', 'x86', 'arm64')][string]$Arch = 'x64')
    $best = $null; $top = -1000
    foreach ($a in $Assets) {
        $n = ([string]$a.name).ToLowerInvariant()
        if ($n -notmatch '\.(exe|msi)$') { continue }
        if ($n -match 'linux|macos|darwin|osx|android|symbols|debug|uninstall|portable') { continue }
        $isArm = $n -match 'arm64|aarch64|armv?\d|[-_.]arm[-_.]'
        $is64 = $n -match 'x86[_-]64|x64|amd64|win64|64-?bit'
        $is32 = (-not $is64) -and ($n -match 'x86|ia32|i[36]86|win32|32-?bit')
        if ($isArm -and $Arch -ne 'arm64') { continue }
        if ($is64 -and $Arch -eq 'x86') { continue }
        $s = 0
        if ($n -match 'setup|install') { $s += 20 }
        if ($n -match '\.msi$') { $s += 15 }
        if ($isArm) { $s += 12 } elseif ($is64) { $s += 10 } elseif ($is32) { $s += $(if ($Arch -eq 'x86') { 10 } else { -30 }) }
        if ($s -gt $top) { $top = $s; $best = $a }
    }
    return $best
}

function Get-GitHubRelease {
    # Фон. Последний релиз: версия, дата и файл для этого ПК. Asset = $null - ставить нечего.
    param([string]$Repo)
    $r = Invoke-GitHubApi ('repos/' + $Repo + '/releases/latest')
    $arch = 'x64'
    if (-not [Environment]::Is64BitOperatingSystem) { $arch = 'x86' }
    elseif ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64' -or $env:PROCESSOR_ARCHITEW6432 -eq 'ARM64') { $arch = 'arm64' }
    $a = Select-GitHubAsset -Assets @($r.assets) -Arch $arch
    $asset = $null
    if ($a) {
        $sha = ''
        if ([string]$a.digest -match '^sha256:([0-9a-fA-F]{64})$') { $sha = $Matches[1].ToLowerInvariant() }
        $asset = @{ Name = [System.IO.Path]::GetFileName([string]$a.name); Url = [string]$a.browser_download_url; Size = [double]$a.size; Sha256 = $sha }
    }
    $date = ''
    try { $date = ([datetime]$r.published_at).ToString('dd.MM.yyyy') } catch {}
    return @{ Repo = $Repo; Tag = [string]$r.tag_name; Date = $date; Asset = $asset }
}

function Get-InstallerKind {
    # Чем собран установщик - от этого зависят ключи тихой установки. '' - обычная программа, а не установщик.
    param([string]$Path)
    if ($Path -match '(?i)\.msi$') { return 'msi' }
    $fs = [System.IO.File]::OpenRead($Path)
    try {
        $len = [int][Math]::Min($fs.Length, 4MB)
        $buf = New-Object byte[] $len
        $got = 0
        while ($got -lt $len) { $k = $fs.Read($buf, $got, $len - $got); if ($k -le 0) { break }; $got += $k }
    } finally { $fs.Dispose() }
    $t = [System.Text.Encoding]::GetEncoding(28591).GetString($buf, 0, $got)
    if ($t.Contains('.wixburn')) { return 'burn' }
    if ($t.Contains('Inno Setup') -or $t.Contains('JR.Inno.Setup')) { return 'inno' }
    if ($t.Contains('Nullsoft.NSIS') -or $t.Contains('NullsoftInst')) { return 'nsis' }
    return ''
}

function Save-GitHubAsset {
    # Скачивает файл релиза с прогрессом; «Остановить» работает.
    param([string]$Url, [string]$Path, [string]$Label)
    $u = [uri]$Url
    if ($u.Scheme -ne 'https' -or $u.Host -ne 'github.com') { throw 'GitHub вернул странный адрес файла - загрузка отменена' }
    $rq = [System.Net.HttpWebRequest]::Create($u)
    $rq.UserAgent = 'PotatoPC'; $rq.Timeout = 30000; $rq.ReadWriteTimeout = 60000
    $rs = $null; $in = $null; $fs = $null
    try {
        $rs = $rq.GetResponse(); $in = $rs.GetResponseStream(); $fs = [System.IO.File]::Create($Path)
        $total = [double]$rs.ContentLength; $done = 0.0; $last = [datetime]::MinValue
        $buf = New-Object byte[] 262144
        while (($k = $in.Read($buf, 0, $buf.Length)) -gt 0) {
            if (Test-JobCancel) { throw 'отменено' }
            $fs.Write($buf, 0, $k); $done += $k
            if (((Get-Date) - $last).TotalMilliseconds -gt 300) {
                $last = Get-Date
                Set-JobProgress $(if ($total -gt 0) { $done / $total } else { -1 }) ('Скачиваю ' + $Label + ': ' + (Format-Size $done))
            }
        }
        if ($total -gt 0 -and $done -ne $total) { throw 'загрузка оборвалась; повторите' }
    } finally {
        if ($fs) { $fs.Dispose() }; if ($in) { $in.Dispose() }; if ($rs) { $rs.Dispose() }
    }
}

function Install-GitHubApp {
    <#
      Фон. Ставит программу из последнего релиза GitHub.
      -Release: уже показанный пользователю релиз (ставим именно его). -AllowNoHash: пользователь согласился
      на файл, для которого GitHub не указал контрольную сумму.
      Возвращает @{ Ok; Why; Saved } (Saved - файл в «Загрузках», если это не установщик).
    #>
    param([string]$Repo, [string]$Name = '', $Release = $null, [switch]$AllowNoHash)
    if (-not $Name) { $Name = ($Repo -split '/')[-1] }
    $res = @{ Ok = $false; Why = ''; Saved = '' }
    $dir = Join-Path $WorkFolder ('github-' + [guid]::NewGuid().ToString('N'))
    try {
        Write-Log ('Установка с GitHub: ' + $Name + ' (' + $Repo + ')')
        Set-JobProgress -1 ('Ищу последний релиз ' + $Name)
        $rel = if ($Release) { $Release } else { Get-GitHubRelease -Repo $Repo }
        if (-not $rel.Asset) { throw 'в последнем релизе нет установщика для этого ПК' }
        if (-not $rel.Asset.Sha256 -and -not $AllowNoHash) { throw 'GitHub не указал контрольную сумму файла - проверить его нельзя' }
        New-Item -ItemType Directory -Path $dir -Force -ErrorAction Stop | Out-Null
        $file = Join-Path $dir ($rel.Asset.Name -replace '[^A-Za-z0-9._+-]', '_')
        Save-GitHubAsset -Url $rel.Asset.Url -Path $file -Label $Name
        if ($rel.Asset.Sha256) {
            if ((Get-FileHash -LiteralPath $file -Algorithm SHA256 -ErrorAction Stop).Hash -ne $rel.Asset.Sha256) { throw 'контрольная сумма не совпала - файл повреждён или подменён, установка отменена' }
            Write-Log ('     ' + $rel.Asset.Name + ' ' + $rel.Tag + ': контрольная сумма совпала') 'ok'
        }
        if ((Get-AuthenticodeSignature -LiteralPath $file).Status -eq 'HashMismatch') { throw 'цифровая подпись файла нарушена - установка отменена' }
        if (Test-JobCancel) { throw 'отменено' }

        $kind = Get-InstallerKind -Path $file
        if (-not $kind) {
            # Не установщик, а сама программа: кладём в «Загрузки», сами не запускаем.
            $dl = Join-Path $env:USERPROFILE 'Downloads'
            if (-not (Test-Path -LiteralPath $dl)) { New-Item -ItemType Directory -Path $dl -Force -ErrorAction Stop | Out-Null }
            $to = Join-Path $dl ([System.IO.Path]::GetFileName($file))
            Copy-Item -LiteralPath $file -Destination $to -Force -ErrorAction Stop
            $res.Ok = $true; $res.Saved = $to
            Write-Log ($Name + ' работает без установки, файл лежит в «Загрузках»: ' + $to) 'ok'
            Add-History -Kind 'app' -Name ('Скачано с GitHub: ' + $Name + ' ' + $rel.Tag)
            return $res
        }
        Set-JobProgress -1 ('Устанавливаю ' + $Name)
        $exe = $file; $al = ''
        switch ($kind) {
            'msi'  { $exe = Join-Path $env:WINDIR 'System32\msiexec.exe'; $al = '/i "' + $file + '" /qn /norestart' }
            'inno' { $al = '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP-' }
            'nsis' { $al = '/S' }
            'burn' { $al = '/quiet /norestart' }
        }
        $r = Invoke-ProcessLive -FilePath $exe -Arguments $al -TimeoutSec 1200 -Quiet
        if ($r.Cancelled) { throw 'отменено' }
        if ($r.TimedOut) { throw 'установщик не закончил за 20 минут и был остановлен' }
        # 3010 и 1641 - установлено, нужна перезагрузка.
        if ($r.Code -eq 1618) { throw 'сейчас идёт другая установка Windows, повторите позже' }
        if (@(0, 3010, 1641) -notcontains $r.Code) { throw ('установщик вернул код ' + $r.Code) }
        $res.Ok = $true
        Write-Log ('Установлено с GitHub: ' + $Name + ' ' + $rel.Tag + $(if ($r.Code -ne 0) { ' (нужна перезагрузка)' } else { '' })) 'ok'
        Add-History -Kind 'app' -Name ('Установка с GitHub: ' + $Name + ' ' + $rel.Tag)
    } catch {
        $res.Why = $_.Exception.Message
        Write-Log ('Установка с GitHub не удалась: ' + $Name + ' - ' + $res.Why) 'err'
        Add-History -Kind 'app' -Name ('Установка с GitHub: ' + $Name) -Result 'fail' -Detail $res.Why
    } finally {
        try { if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction Stop } } catch {}
        Set-JobProgress 1 ''
    }
    return $res
}

function Install-CatalogApps {
    # Фон. Отмеченные программы: сначала winget, потом GitHub. Apps - @{ Id; Name; Portable }.
    param([object[]]$Apps)
    $ok = 0; $fail = @()
    $wg = @($Apps | Where-Object { $_.Id -notlike 'gh:*' })
    if ($wg.Count) {
        if (Get-WingetPath) {
            $r = Install-WingetPackages -Ids @($wg | ForEach-Object { $_.Id }) -Mode install
            $ok += $r.Ok
            foreach ($a in $wg) {
                if (@($r.Fail) -contains $a.Id) { $fail += $a.Name }
                elseif ($a.Portable) { New-PortableShortcut -Id $a.Id -Name $a.Name }
            }
        } else {
            Write-Log 'winget не найден - программы из него пропущены' 'err'
            $fail += @($wg | ForEach-Object { $_.Name + ' (нет winget)' })
        }
    }
    foreach ($a in @($Apps | Where-Object { $_.Id -like 'gh:*' })) {
        if (Test-JobCancel) { break }
        $r = Install-GitHubApp -Repo (ConvertTo-GitHubRepo $a.Id) -Name $a.Name
        if ($r.Ok) { $ok++ } else { $fail += ($a.Name + ' - ' + $r.Why) }
    }
    return @{ Ok = $ok; Fail = $fail }
}

function Select-PortableExe {
    # Главный exe программы без установщика: имя похоже на название, иначе самый большой.
    param([object[]]$Files, [string]$Name)
    $k = Get-ProgramNameKey $Name
    $list = @($Files | Where-Object { $_.Name -notmatch '(?i)unins|updater|crash|helper' })
    $hit = @($list | Where-Object { $b = Get-ProgramNameKey ($_.Name -replace '(?i)\.exe$', ''); $b.Length -ge 3 -and ($b.StartsWith($k) -or $k.StartsWith($b)) } | Sort-Object { $_.Name.Length })
    if ($hit.Count) { return $hit[0] }
    return @($list | Sort-Object { $_.Length } -Descending)[0]
}

function New-PortableShortcut {
    # winget просто распаковывает такие программы и ярлык не делает - без него их не найти.
    param([string]$Id, [string]$Name)
    try {
        $roots = @((Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Packages'), (Join-Path $env:ProgramFiles 'WinGet\Packages'))
        foreach ($root in $roots) {
            if (-not (Test-Path -LiteralPath $root)) { continue }
            foreach ($d in @(Get-ChildItem -LiteralPath $root -Directory | Where-Object { $_.Name.StartsWith($Id + '_', 'OrdinalIgnoreCase') })) {
                $exe = Select-PortableExe -Files @(Get-ChildItem -LiteralPath $d.FullName -Recurse -Filter '*.exe' -File -ErrorAction SilentlyContinue) -Name $Name
                if (-not $exe) { continue }
                $lnk = Join-Path ([Environment]::GetFolderPath('Programs')) (($Name -replace '[\\/:*?"<>|]', '') + '.lnk')
                $sh = New-Object -ComObject WScript.Shell
                $s = $sh.CreateShortcut($lnk)
                $s.TargetPath = $exe.FullName; $s.WorkingDirectory = $exe.DirectoryName
                $s.Save()
                Write-Log ('     ' + $Name + ': ярлык добавлен в меню «Пуск»') 'ok'
                return
            }
        }
    } catch { Write-Log ('Не удалось создать ярлык ' + $Name + ': ' + $_.Exception.Message) 'warn' }
}

function Get-GitHubInstalled {
    # Фон. Какие программы каталога «только с GitHub» уже стоят: Id -> версия (по списку программ Windows).
    param([object[]]$Apps)
    $out = @{}
    if (-not @($Apps).Count) { return $out }
    $inst = @(Get-InstalledPrograms)
    foreach ($a in $Apps) {
        $k = Get-ProgramNameKey $(if ($a.InstName) { $a.InstName } else { $a.Name })
        foreach ($p in $inst) { if ((Get-ProgramNameKey $p.Name) -eq $k) { $out[$a.Id] = [string]$p.Version; break } }
    }
    return $out
}
