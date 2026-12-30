# PAGE: history
# TITLE: История и откаты
# ICON: history
# ORDER: 95
# NAV: footer

$script:HiUi = $null
$script:HistoryIcons = @{ plugin = 'bolt'; clean = 'broom'; startup = 'power'; app = 'box'; drivers = 'chip'; users = 'users'; protect = 'shield'; service = 'wrench'; maintenance = 'clock'; test = 'gauge'; report = 'report'; restore = 'flag'; optimize = 'play'; network = 'network'; uninstall = 'trash'; firewall = 'ban'; look = 'monitor' }

function Build-Page_history {
    $ui = @{}
    $rp = New-Button -Text 'Создать точку' -Icon 'flag' -OnClick {
        $this.IsEnabled = $false
        Start-BgTask -Name 'Точка восстановления' -Script { New-RestorePoint -Description 'PotatoPC: вручную' } -OnDone { $script:HiUi.Create.IsEnabled = $true; Update-RestorePoints } | Out-Null
    }
    $rs = New-Button -Text 'Восстановление Windows' -Kind Ghost -OnClick { Start-Process (Join-Path $env:WINDIR 'System32\rstrui.exe') }
    $L = New-PageLayout -Title 'История и откаты' -Subtitle 'Точки восстановления Windows и всё, что менял PotatoPC' -HeaderRight @((New-Button -Text 'Обновить' -Icon 'refresh' -OnClick { Show-Page_history }), $rs, $rp)
    $ui.Create = $rp
    [void]$L.Body.Children.Add((New-Hint -Text 'Откат к точке возвращает системные файлы, драйверы, реестр и программы к состоянию на её дату. Документы, фото и загрузки не трогаются. Компьютер перезагрузится. Отдельный твик откатывается кнопкой у самого твика на странице «Твики».' -Kind 'info'))
    $ui.Points = New-Section -Title 'Точки восстановления Windows'
    [void]$L.Body.Children.Add($ui.Points.Root)
    $rep = New-Button -Text 'Отчёт о проделанной работе' -Kind Ghost -OnClick {
        $f = Join-Path $ReportFolder 'test-last.json'
        if (-not (Test-Path -LiteralPath $f)) { Show-Info 'Отчёт строится вместе с результатами теста. Откройте «Тест ПК» и запустите тест - в отчёт попадут и выполненные работы.'; return }
        try { $t = Get-Content -LiteralPath $f -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop; $file = New-MasterReport -Test $t; Open-Path $file } catch { Write-Log ('Отчёт: ' + $_.Exception.Message) 'err' }
    }
    $ui.Log = New-Section -Title 'Журнал действий' -Right @($rep)
    [void]$L.Body.Children.Add($ui.Log.Root)
    $script:HiUi = $ui
    return $L.Root
}

function Show-Page_history {
    param($Arg)
    $ui = $script:HiUi
    # Журнал
    $ui.Log.Body.Children.Clear()
    $h = @(Get-History -Last 300)
    $ui.Log.Header.Text = 'Журнал действий · ' + $h.Count
    if ($h.Count -eq 0) { [void]$ui.Log.Body.Children.Add((New-Placeholder 'PotatoPC пока ничего не менял на этом компьютере.')) }
    $lastDay = ''
    foreach ($x in ($h | Select-Object -First 150)) {
        $t = [datetime]$x.Time
        $day = $t.ToString('dd MMMM yyyy')
        if ($day -ne $lastDay) {
            [void]$ui.Log.Body.Children.Add((New-Text -Text $day -Size 12 -Color 'Muted' -Weight 'SemiBold' -Margin (16, 12, 16, 4)))
            $lastDay = $day
        }
        $icon = $script:HistoryIcons[[string]$x.Kind]; if (-not $icon) { $icon = 'info' }
        $ok = $x.Result -eq 'ok'
        $right = @((New-Text -Text $t.ToString('HH:mm') -Size 12 -Color 'Muted'))
        if (-not $ok) { $right = @((New-Badge 'ошибка' 'bad')) + $right }
        # Исправления реестра и остатки программ сохраняют копию - их можно откатить
        if ($ok -and $x.Ref -and [string]$x.Kind -in @('registry', 'uninstall', 'users', 'protect') -and [string]$x.Name -notlike 'Откат*' -and (Test-Path -LiteralPath ([string]$x.Ref) -PathType Container)) {
            if (@(Get-ChildItem -LiteralPath ([string]$x.Ref) -File -Recurse -ErrorAction SilentlyContinue | Where-Object { $_.Extension -eq '.reg' -or $_.Name -eq 'tasks.json' }).Count) {
                $rb = New-Button -Text 'Откатить' -Icon 'undo' -Kind Small -Tag ([string]$x.Ref) -OnClick {
                    $warn = if ((Split-Path ([string]$this.Tag) -Leaf) -like 'defender-*') { "ВНИМАНИЕ: Защитник Windows снова станет таким, каким был до включения, то есть, скорее всего, выключенным.`n`n" } else { '' }
                    if (-not (Show-Confirm -Message ($warn + 'Вернуть ключи реестра (и задачи) из копии?' + "`n`n" + $this.Tag) -Title 'Откат' -Warning)) { return }
                    Start-BgTask -Name 'Откат реестра' -Vars @{ F = $this.Tag } -Script { Restore-RegistryBackup -Folder $F } -OnDone { Show-Page_history } | Out-Null
                }
                $right = @($rb) + $right
            }
        }
        # Сеть: прежние IP и DNS (net-*.json) или прежний файл hosts
        if ($x.Ref -and [string]$x.Ref -match '\\(net-[\d-]+\.json|hosts-[\d-]+\.txt)$' -and (Test-Path -LiteralPath ([string]$x.Ref) -PathType Leaf)) {
            $nb = New-Button -Text 'Откатить' -Icon 'undo' -Kind Small -Tag ([string]$x.Ref) -OnClick {
                $hosts = (Split-Path ([string]$this.Tag) -Leaf) -like 'hosts-*'
                $m = if ($hosts) { 'Вернуть прежний файл hosts?' } else { 'Вернуть IP-адреса и DNS, какими они были до этого изменения? Связь может пропасть на несколько секунд. После сброса сети сначала перезагрузите компьютер.' }
                if (-not (Show-Confirm -Message ($m + "`n`n" + $this.Tag) -Title 'Откат' -Warning)) { return }
                Start-BgTask -Name 'Откат сети' -Vars @{ F = [string]$this.Tag; H = $hosts } -Script {
                    if ($H) { if (Restore-HostsBackup -File $F) { Add-History -Kind 'network' -Name 'Откат файла hosts' } } else { [void](Restore-NetSnapshot -File $F) }
                } -OnDone { Show-Page_history } | Out-Null
            }
            $right = @($nb) + $right
        }
        # Внешний вид: снимок старых значений look-*.json
        if ($ok -and [string]$x.Kind -eq 'look' -and $x.Ref -and (Test-Path -LiteralPath ([string]$x.Ref) -PathType Leaf)) {
            $lb = New-Button -Text 'Откатить' -Icon 'undo' -Kind Small -Tag ([string]$x.Ref) -OnClick {
                if (-not (Show-Confirm -Message 'Вернуть внешний вид, каким он был до этого изменения? Проводник перезапустится.' -Title 'Откат')) { return }
                Start-BgTask -Name 'Откат внешнего вида' -Vars @{ F = $this.Tag } -Script { Restore-LookSnapshot -File $F } -OnDone { Show-Page_history } | Out-Null
            }
            $right = @($lb) + $right
        }
        # Запрет доступа в интернет (страница «Сеть») снимается одной кнопкой, пока правило ещё есть
        if ($ok -and [string]$x.Kind -eq 'firewall' -and $x.Ref -and (Get-NetFirewallRule -Name ([string]$x.Ref) -ErrorAction SilentlyContinue)) {
            $fb = New-Button -Text 'Разрешить снова' -Icon 'undo' -Kind Small -Tag ([string]$x.Ref) -OnClick {
                $id = [string]$this.Tag
                Start-BgTask -Name 'Снятие запрета' -Vars @{ Id = $id } -Script { Remove-NetAppBlock -Id $Id } -OnDone { Show-Page_history } | Out-Null
            }
            $right = @($fb) + $right
        }
        $main = New-Text -Text ([string]$x.Name) -Size 13
        if ($x.Detail) { $main.ToolTip = [string]$x.Detail }
        [void]$ui.Log.Body.Children.Add((New-Row -Left (New-Icon -Name $icon -Size 16 -Color $(if ($ok) { 'Muted' } else { 'Bad' })) -Main $main -Right $right -Padding (16, 6, 16, 6)))
    }
    Update-RestorePoints
}

function Update-RestorePoints {
    $ui = $script:HiUi
    if (-not $ui) { return }
    $ui.Points.Body.Children.Clear()
    [void]$ui.Points.Body.Children.Add((New-Placeholder))
    Start-BgTask -Name 'Точки восстановления' -Silent -Script {
        $pts = @()
        try { $pts = @(Get-ComputerRestorePoint -ErrorAction Stop | Sort-Object SequenceNumber -Descending | ForEach-Object { @{ Seq = [int]$_.SequenceNumber; Desc = [string]$_.Description; Type = [int]$_.RestorePointType; Time = $_.ConvertToDateTime($_.CreationTime) } }) } catch {}
        $disabled = $false
        try { $v = Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\SystemRestore' -Name DisableSR -ErrorAction Stop; $disabled = ($v.DisableSR -eq 1) } catch {}
        return @{ Points = $pts; Disabled = $disabled }
    } -OnDone {
        param($r)
        $ui = $script:HiUi
        $ui.Points.Body.Children.Clear()
        if (-not $r) { return }
        $ui.Points.Header.Text = 'Точки восстановления Windows' + $(if (@($r.Points).Count) { ' · ' + @($r.Points).Count } else { '' })
        if (@($r.Points).Count -eq 0) {
            $en = New-Button -Text 'Включить защиту системы' -Kind Small -OnClick {
                $this.IsEnabled = $false
                Start-BgTask -Name 'Защита системы' -Script {
                    Enable-ComputerRestore -Drive ($env:SystemDrive + '\') -ErrorAction Stop
                    [void](Invoke-ProcessLive -FilePath (Join-Path $env:WINDIR 'System32\vssadmin.exe') -Arguments ('resize shadowstorage /for=' + $env:SystemDrive + ' /on=' + $env:SystemDrive + ' /maxsize=5%') -TimeoutSec 60 -Quiet)
                    Write-Log ('Защита системы включена для ' + $env:SystemDrive + ' (до 5% диска)') 'ok'
                    Add-History -Kind 'restore' -Name 'Включена защита системы'
                    [void](New-RestorePoint -Description 'PotatoPC: первая точка')
                } -OnDone { Update-RestorePoints } | Out-Null
            }
            $msg = if ($r.Disabled) { 'Защита системы запрещена политикой - точки восстановления не создаются.' } else { 'Точек восстановления нет. Скорее всего, защита системы выключена - без неё откатить Windows целиком не получится.' }
            [void]$ui.Points.Body.Children.Add((New-Row -Left (New-Icon -Name 'warn' -Size 18 -Color 'Warn') -Main (New-Text -Text $msg -Size 13 -Wrap) -Right @($en)))
            return
        }
        $first = $true
        foreach ($p in $r.Points) {
            $mine = $p.Desc -like 'PotatoPC*'
            $sub = $p.Time.ToString('dd.MM.yyyy HH:mm') + ' · ' + (Get-RestorePointKind $p.Type) + $(if ($first) { ' · самая новая' } else { '' })
            $b = New-Button -Text 'Откатить' -Icon 'undo' -Kind Small -Tag $p -OnClick { Invoke-RestoreToPoint -Point $this.Tag }
            [void]$ui.Points.Body.Children.Add((New-Row -Left (New-Icon -Name 'flag' -Size 16 -Color $(if ($mine) { 'Accent' } else { 'Muted' })) -Main (New-TitleBlock -Title $p.Desc -Sub $sub) -Right @($b) -Padding (16, 8, 16, 8)))
            $first = $false
        }
    } | Out-Null
}

function Get-RestorePointKind {
    param([int]$Type)
    switch ($Type) { 0 { 'установка программы' } 1 { 'удаление программы' } 10 { 'установка драйвера' } 12 { 'изменение настроек' } 13 { 'отменённая операция' } default { 'системная' } }
}

function Invoke-RestoreToPoint {
    param($Point)
    $when = $Point.Time.ToString('dd.MM.yyyy HH:mm')
    $msg = 'Откатить Windows к точке «' + $Point.Desc + '» от ' + $when + "?`n`n" +
           "Компьютер СРАЗУ перезагрузится - сохраните открытые документы.`n" +
           'Программы и драйверы, установленные после ' + $when + ", пропадут, а удалённые после этой даты вернутся. Документы, фото и загрузки не трогаются.`n`n" +
           'Если результат не понравится, откат можно отменить: перед ним Windows сама создаёт новую точку.'
    if (-not (Show-Confirm -Message $msg -Title 'Откат Windows' -Warning)) { return }
    Add-History -Kind 'restore' -Name ('Откат Windows к точке: ' + $Point.Desc + ' (' + $when + ')')
    Write-Log ('Откат Windows к точке «' + $Point.Desc + '» - компьютер перезагрузится') 'warn'
    Start-BgTask -Name 'Откат Windows' -Vars @{ Seq = $Point.Seq } -Script {
        try { Restore-Computer -RestorePoint $Seq -Confirm:$false -ErrorAction Stop; return $true }
        catch { Write-Log ('Откат не запустился: ' + $_.Exception.Message + '. Попробуйте кнопку «Восстановление Windows».') 'err'; return $false }
    } | Out-Null
}
