# PAGE: tweaks
# TITLE: Твики
# ICON: bolt
# ORDER: 20

$script:TwUi = $null
$script:PluginStatesStamp = $null
$script:TweakListStale = $false

function Build-Page_tweaks {
    $ui = @{ Rows = @{}; Sections = @{}; Chips = @{}; Filter = 'all'; PresetChips = @{} }
    $ui.Search = New-TextInput -Placeholder 'Поиск по твикам' -Clear -Width 260
    $ui.Search.Add_TextChanged({ Update-TweakFilter })
    $reload = New-Button -Text 'Обновить' -Icon 'refresh' -ToolTip 'Перечитать папку scripts (например, после добавления плагина)' -OnClick { Initialize-TweakList -Reload }
    $setBtn = New-Button -Text 'Набор' -Icon 'save' -ToolTip 'Сохранить отмеченные твики в файл или загрузить набор - чтобы настроить другие ПК так же' -OnClick {
        Show-ActionMenu -Anchor $this -Items @(
            @{ Text = 'Сохранить отмеченные в файл…'; OnClick = { Export-TweakSet } }
            @{ Text = 'Загрузить набор из файла…'; OnClick = { Import-TweakSet } }
        )
    }
    $setBtn.Margin = New-Thickness 0, 0, 10, 0
    $ab = New-ActionBar
    $ui.Bar = $ab
    $ui.RpChk = New-CheckBox -Text 'Точка восстановления' -Checked $true -ToolTip 'Создать точку восстановления Windows перед изменениями'
    $ui.RebootChk = New-CheckBox -Text 'После:' -ToolTip 'Перезагрузить или выключить компьютер после применения (даже если были ошибки)'
    # Переключатель режима: влево - перезагрузка (по умолчанию), вправо - выключение.
    $ui.PowerOff = $false
    $ui.PowerBtn = New-Stack -Orientation Horizontal
    $ui.PowerBtn.ToolTip = 'Влево - перезагрузить, вправо - выключить'
    $ui.PwrRestartLbl = New-Text -Text 'Перезагрузить' -Size 13 -Color 'Text'
    $ui.PwrOffLbl = New-Text -Text 'Выключить' -Size 13 -Color 'Muted'
    $ui.PwrToggle = New-Toggle -Checked $false -OnClick {
        $u = $script:TwUi
        $u.PowerOff = [bool]$this.IsChecked
        $u.PwrRestartLbl.Foreground = Get-Brush $(if ($u.PowerOff) { 'Muted' } else { 'Text' })
        $u.PwrOffLbl.Foreground = Get-Brush $(if ($u.PowerOff) { 'Text' } else { 'Muted' })
        $u.RebootChk.IsChecked = $true
    }
    $ui.PwrToggle.Margin = New-Thickness 8, 0, 8, 0
    foreach ($x in @($ui.PwrRestartLbl, $ui.PwrToggle, $ui.PwrOffLbl)) { $x.VerticalAlignment = 'Center'; [void]$ui.PowerBtn.Children.Add($x) }
    $ui.ApplyBtn = New-Button -Text 'Применить' -Icon 'play' -Kind Primary -OnClick { Start-TweakApply }
    foreach ($x in @($ui.RpChk, $ui.RebootChk, $ui.PowerBtn, $ui.ApplyBtn)) { $x.Margin = New-Thickness 22, 0, 0, 0; $x.VerticalAlignment = 'Center'; [void]$ab.Right.Children.Add($x) }
    $ui.PowerBtn.Margin = New-Thickness 8, 0, 0, 0
    $L = New-PageLayout -Title 'Твики' -Subtitle 'Каждый твик - отдельный скрипт-плагин. Отметьте нужные и примените.' -HeaderRight @($ui.Search, $setBtn, $reload) -ActionBar $ab.Root
    $ui.Body = $L.Body
    $ui.Scroll = $L.Scroll

    $ui.ChipPanel = New-Object System.Windows.Controls.WrapPanel
    [void]$L.Body.Children.Add($ui.ChipPanel)
    $pp = New-Object System.Windows.Controls.WrapPanel
    $pp.Margin = New-Thickness 0, 0, 0, 10
    $pl = New-Text -Text 'Отметить пресет:' -Size 13 -Color 'Muted' -Margin (0, 0, 10, 8)
    [void]$pp.Children.Add($pl)
    foreach ($k in @('potato', 'office', 'game')) {
        $b = New-Button -Text $script:PresetInfo[$k].Title -Kind Chip -Tag $k -OnClick { Select-TweakPreset -Preset $this.Tag }
        $ui.PresetChips[$k] = $b
        [void]$pp.Children.Add($b)
    }
    $none = New-Button -Text 'Снять всё' -Kind Chip -OnClick { Select-TweakPreset -Preset '' }
    [void]$pp.Children.Add($none)
    [void]$L.Body.Children.Add($pp)
    $ui.List = New-Stack
    [void]$L.Body.Children.Add($ui.List)

    $drop = New-Stack -Orientation Horizontal
    [void]$drop.Children.Add((New-Icon -Name 'plug' -Size 20 -Color 'Muted'))
    $dt = New-Text -Text ('Свои плагины: положите .ps1 с шапкой # NAME / # DESC / # TAGS в папку scripts\<раздел>\ - он появится здесь после «Обновить». Подробности - docs\PLUGINS.md.') -Size 13 -Color 'Muted' -Wrap -Margin (12, 0, 12, 0)
    $dt.MaxWidth = 620
    [void]$drop.Children.Add($dt)
    $of = New-Button -Text 'Открыть папку' -Kind Ghost -OnClick { Open-Path $ScriptsFolder }
    [void]$drop.Children.Add($of)
    $dc = New-Card -Child $drop -Padding (16, 12, 16, 12) -Margin (0, 0, 0, 16) -Background 'Bg'
    $dc.BorderBrush = Get-Brush '#3A404C'
    $dc.BorderThickness = New-Thickness 1.5
    [void]$L.Body.Children.Add($dc)

    $script:TwUi = $ui
    Initialize-TweakList
    return $L.Root
}

function Show-Page_tweaks {
    param($Arg)
    # Твики могли применить с других страниц (Главная, Защита) - перечитываем отметки «✓ применено».
    if ($script:TweakListStale -and $script:TwUi) { $script:TweakListStale = $false; Initialize-TweakList }
    if ($Arg -and $Arg.Preset) { Select-TweakPreset -Preset $Arg.Preset }
    if ($Arg -and $Arg.SetFile) { Import-TweakSet -Source $Arg.SetFile }
    if ($Arg -and $Arg.Category) { Set-TweakFilter -Filter $Arg.Category }
    if (-not $script:PluginStatesStamp -or ((Get-Date) - $script:PluginStatesStamp).TotalMinutes -gt 2) { Update-TweakStates }
}

function Initialize-TweakList {
    param([switch]$Reload)
    $ui = $script:TwUi
    $checked = @{}
    foreach ($k in $ui.Rows.Keys) { if ($ui.Rows[$k].Check.IsChecked) { $checked[$k] = $true } }
    $plugins = @(Get-Plugins -Force:$Reload | Where-Object { -not $_.IsUndo })
    $ui.Plugins = $plugins
    $ui.Rows = @{}; $ui.Sections = @{}
    $ui.List.Children.Clear()
    $ui.ChipPanel.Children.Clear(); $ui.Chips = @{}
    $mk = {
        param($id, $text)
        $b = New-Button -Text $text -Kind Chip -Tag $id -OnClick { Set-TweakFilter -Filter $this.Tag }
        $script:TwUi.Chips[$id] = $b
        [void]$script:TwUi.ChipPanel.Children.Add($b)
    }
    & $mk 'all' ('Все  ' + $plugins.Count)
    $applied = Get-LastApplied
    foreach ($grp in @($plugins | Group-Object CatNum | Sort-Object Name)) {
        $first = $grp.Group[0]
        & $mk $grp.Name ($first.Category + '  ' + $grp.Count)
        $undo = @(Get-UndoPlugins -CatNum $grp.Name)
        $right = @()
        if ($undo.Count -gt 0) {
            $right += New-Button -Text 'Откатить раздел' -Icon 'undo' -Kind Ghost -Tag $grp.Name -OnClick { Start-TweakUndo -CatNum $this.Tag }
        }
        $sec = New-Section -Title $first.Category -Right $right
        # Твики вне пресетов - первыми в разделе: их легко пропустить, ни один пресет их не отметит.
        foreach ($p in @($grp.Group | Sort-Object @{ Expression = { @($_.Presets).Count -gt 0 } }, Num, Name)) {
            $chk = New-CheckBox -Checked ([bool]$checked[$p.Id]) -Tag $p.Id -OnChange { Update-TweakSelection }
            $iconName = if ($script:IconPaths.ContainsKey($p.Icon)) { $p.Icon } elseif ($script:CategoryIcons.ContainsKey($p.CatNum)) { $script:CategoryIcons[$p.CatNum] } else { 'plug' }
            $tile = New-IconTile -Icon $iconName -Color $(if ($p.Trusted) { 'Accent' } else { 'Info' })
            $left = New-Stack -Orientation Horizontal -Children @($chk, $tile)
            $tile.Margin = New-Thickness 12, 0, 0, 0
            $sub = $p.Desc
            $main = New-TitleBlock -Title $p.Name -Sub $sub
            $main.Children[1].TextTrimming = 'CharacterEllipsis'
            $main.ToolTip = $p.Desc
            $status = New-Text -Text '' -Size 11 -Color 'Ok'
            if ($applied.ContainsKey($p.Id)) { $status.Text = '✓ применено ' + ([datetime]$applied[$p.Id]).ToString('dd.MM') }
            $right = @($status)
            if (-not $p.Trusted) { $right += New-Badge 'Сторонний плагин' 'info' }
            if ($p.Win11Only) {
                $w11 = New-Badge 'Windows 11' 'info'
                $w11.ToolTip = 'Твик только для Windows 11'
                $right += $w11
            }
            if (-not $p.Applicable) {
                $nb = New-Badge 'Недоступно' 'info'
                $nb.ToolTip = $p.BlockReason
                $right += $nb
            }
            foreach ($pr in $p.Presets) { if ($script:PresetInfo.Contains($pr)) { $right += New-OutlineChip $script:PresetInfo[$pr].Title } }
            if (@($p.Presets).Count -eq 0) {
                $np = New-OutlineChip 'вне пресетов'
                $np.BorderBrush = Get-Brush 'Accent'; $np.Child.Foreground = Get-Brush 'Accent'
                $np.ToolTip = 'Не входит ни в один пресет - отметьте сами, если нужно'
                $right += $np
            }
            $right += New-RiskBadge $p.Risk
            $undoTip = if ($p.UndoId) { 'Откатить этот твик' } else { 'Разовое действие - откатывать нечего' }
            $ub = New-Button -Text '' -Icon 'undo' -Kind Ghost -Tag $p.Id -ToolTip $undoTip -OnClick { Start-TweakUndo -Id $this.Tag }
            $ub.Content.Children[1].Visibility = 'Collapsed'
            if (-not $p.UndoId) { $ub.IsEnabled = $false; $ub.Opacity = 0.35 }
            [System.Windows.Controls.ToolTipService]::SetShowOnDisabled($ub, $true)
            $right += $ub
            $what = New-Button -Text '' -Icon 'info' -Kind Ghost -Tag $p.Id -ToolTip 'Что именно меняет этот твик' -OnClick { Show-TweakChanges -Id $this.Tag }
            $what.Content.Children[1].Visibility = 'Collapsed'
            $right += $what
            $code = New-Button -Text '' -Icon 'term' -Kind Ghost -Tag $p.Path -ToolTip 'Показать код скрипта' -OnClick { Start-Process notepad.exe -ArgumentList ('"' + $this.Tag + '"') }
            $code.Content.Children[1].Visibility = 'Collapsed'
            $right += $code
            $row = New-Row -Left $left -Main $main -Right $right -Tag $p.Id
            if (-not $p.Applicable) { $chk.IsEnabled = $false; $row.Opacity = 0.55 }
            [void]$sec.Body.Children.Add($row)
            $ui.Rows[$p.Id] = @{ Check = $chk; Row = $row; Plugin = $p; Status = $status; Section = $grp.Name }
        }
        $ui.Sections[$grp.Name] = $sec.Root
        [void]$ui.List.Children.Add($sec.Root)
    }
    $third = @($plugins | Where-Object { -not $_.Trusted })
    if ($third.Count -gt 0) { & $mk 'third' ('Сторонние  ' + $third.Count) }
    if (-not $ui.Chips.ContainsKey($ui.Filter)) { $ui.Filter = 'all' }
    Set-TweakFilter -Filter $ui.Filter
    Update-TweakSelection
    if ($Reload) { Write-Log ('Плагинов найдено: ' + $plugins.Count + $(if ($third.Count) { ', из них сторонних: ' + $third.Count } else { '' })) ; Update-TweakStates }
}

function Set-TweakFilter {
    param([string]$Filter)
    $ui = $script:TwUi
    if (-not $ui.Chips.ContainsKey($Filter)) { $Filter = 'all' }
    $ui.Filter = $Filter
    foreach ($k in $ui.Chips.Keys) { Set-ChipActive -Button $ui.Chips[$k] -Active ($k -eq $Filter) }
    Update-TweakFilter
}

function Update-TweakFilter {
    $ui = $script:TwUi
    if (-not $ui) { return }
    $q = ([string]$ui.Search.Text).Trim().ToLowerInvariant()
    $visibleSec = @{}
    foreach ($r in $ui.Rows.Values) {
        $p = $r.Plugin
        $okCat = ($ui.Filter -eq 'all') -or ($ui.Filter -eq $p.CatNum) -or ($ui.Filter -eq 'third' -and -not $p.Trusted)
        $okQ = (-not $q) -or (($p.Name + ' ' + $p.Desc).ToLowerInvariant().Contains($q))
        $vis = $okCat -and $okQ
        $r.Row.Visibility = if ($vis) { 'Visible' } else { 'Collapsed' }
        if ($vis) { $visibleSec[$r.Section] = $true }
    }
    foreach ($k in $ui.Sections.Keys) { $ui.Sections[$k].Visibility = if ($visibleSec[$k]) { 'Visible' } else { 'Collapsed' } }
}

function Select-TweakPreset {
    param([string]$Preset)
    $ui = $script:TwUi
    $n = 0
    foreach ($r in $ui.Rows.Values) {
        $on = $Preset -and $r.Plugin.Applicable -and ($r.Plugin.Presets -contains $Preset)
        $r.Check.IsChecked = [bool]$on
        if ($on) { $n++ }
    }
    foreach ($k in $ui.PresetChips.Keys) { Set-ChipActive -Button $ui.PresetChips[$k] -Active ($k -eq $Preset) }
    if ($Preset) { Set-TweakFilter -Filter 'all'; Write-Log ('Пресет «' + $script:PresetInfo[$Preset].Title + '»: отмечено ' + $n + ' твиков. Проверьте список и нажмите «Применить».') }
    Update-TweakSelection
}

function Update-TweakSelection {
    $ui = $script:TwUi
    if (-not $ui -or -not $ui.Bar) { return }
    $sel = @($ui.Rows.Values | Where-Object { $_.Check.IsChecked })
    $careful = @($sel | Where-Object { $_.Plugin.Risk -ge 2 }).Count
    $t = $ui.Bar.Text
    $t.Inlines.Clear()
    $t.Inlines.Add((New-Object System.Windows.Documents.Bold (New-Object System.Windows.Documents.Run ([string]$sel.Count))))
    $run = New-Object System.Windows.Documents.Run (' выбрано' + $(if ($careful) { ' · осторожных: ' + $careful } else { '' }))
    $run.Foreground = Get-Brush 'Muted'
    $t.Inlines.Add($run)
    $ui.ApplyBtn.IsEnabled = ($sel.Count -gt 0) -and -not $ui.Running
}

function Update-TweakStates {
    $ui = $script:TwUi
    $plugins = @($ui.Plugins | Where-Object { $_.Check })
    if ($plugins.Count -eq 0) { return }
    $script:PluginStatesStamp = Get-Date
    Start-BgTask -Name 'Проверка твиков' -Silent -Vars @{ P = $plugins } -Script { Get-PluginStates -Plugins $P } -OnDone {
        param($states)
        if (-not $states) { return }
        $ui = $script:TwUi
        foreach ($id in $states.Keys) {
            $r = $ui.Rows[$id]
            if (-not $r) { continue }
            $v = $states[$id]
            if ($v -eq $true) { $r.Status.Text = '✓ применено'; $r.Status.Foreground = Get-Brush 'Ok' }
            elseif ($v -eq $false -and $r.Status.Text -like '✓*') { $r.Status.Text = 'сброшено'; $r.Status.Foreground = Get-Brush 'Muted'; $r.Status.ToolTip = 'Твик применялся раньше, но сейчас настройка другая (откат, обновление Windows или другая программа)' }
        }
    } | Out-Null
}

function Start-TweakApply {
    $ui = $script:TwUi
    $sel = @($ui.Rows.Values | Where-Object { $_.Check.IsChecked } | ForEach-Object { $_.Plugin } | Sort-Object CatNum, Num)
    if ($sel.Count -eq 0) { return }
    $third = @($sel | Where-Object { -not $_.Trusted })
    $msg = 'Применить ' + $sel.Count + ' твиков?' + "`n`n" + ((@($sel | ForEach-Object { '  • ' + $_.Name }) | Select-Object -First 25) -join "`n")
    if ($sel.Count -gt 25) { $msg += "`n  … и ещё " + ($sel.Count - 25) }
    if ($third.Count) { $msg += "`n`nСторонние плагины (не из поставки PotatoPC, выполняются от администратора):`n  • " + (($third | ForEach-Object { $_.Name }) -join "`n  • ") }
    $reboot = [bool]$ui.RebootChk.IsChecked
    $off = [bool]$ui.PowerOff
    if ($reboot) { $msg += "`n`nПосле выполнения компьютер " + $(if ($off) { 'выключится' } else { 'перезагрузится' }) + ' (даже если будут ошибки).' }
    $other = Get-OtherUserWarning
    if ($other) { $msg = $other + "`n`n" + $msg }
    if (-not (Show-Confirm -Message $msg -Title 'Применение твиков' -Warning:([bool]($third.Count -or $other)))) { return }
    $ui.Running = $true
    Update-TweakSelection
    Start-BgTask -Name 'Применение твиков' -Vars @{ Sel = $sel; Rp = [bool]$ui.RpChk.IsChecked; Reboot = $reboot; PowerOff = $off } -Script {
        $r = $null
        try { $r = Invoke-PluginBatch -Plugins $Sel -RestorePoint $Rp -Title 'Применение твиков' }
        finally {
            # Перезагрузка/выключение выполняется даже при ошибках твиков; не выполняется только при отмене.
            if ($Reboot -and -not (Test-JobCancel)) { Request-Reboot -DelaySec 30 -Reason 'PotatoPC: твики применены' -Shutdown:$PowerOff }
        }
        return $r
    } -OnDone {
        param($r)
        $ui = $script:TwUi
        $ui.Running = $false
        foreach ($row in $ui.Rows.Values) { $row.Check.IsChecked = $false }
        Initialize-TweakList
        Update-TweakStates
        if ($r -and $r.Fail -gt 0) { Show-Info -Message ('Выполнено: ' + $r.Ok + ', с ошибкой: ' + $r.Fail + "`n" + ($r.Failed -join "`n") + "`n`nПодробности в журнале внизу окна.") -Title 'Твики' -Icon 'Warning' }
        elseif ($r) { Write-Log 'Часть изменений вступит в силу после перезахода в систему или перезагрузки.' }
    } | Out-Null
}

function Start-TweakUndo {
    # -CatNum: откатить весь раздел; -Id: откатить один твик.
    param([string]$CatNum = '', [string]$Id = '')
    if ($script:TwUi.Running) { Show-Info -Message 'Дождитесь, пока закончатся текущие изменения.' -Title 'Откат'; return }
    if ($Id) {
        $u = Get-UndoPlugin -Id $Id
        if (-not $u) { return }
        $cat = $u.Name
        $msg = 'Откатить твик?' + "`n`n  • " + $u.Name + "`n    " + $u.Desc
        $undo = @($u)
    } else {
        $undo = @(Get-UndoPlugins -CatNum $CatNum)
        if ($undo.Count -eq 0) { return }
        $cat = @($script:TwUi.Plugins | Where-Object { $_.CatNum -eq $CatNum } | Select-Object -First 1).Category
        $msg = 'Вернуть настройки раздела «' + $cat + '» к заводским?' + "`n`n" + (($undo | ForEach-Object { '  • ' + $_.Name }) -join "`n")
    }
    if (-not (Show-Confirm -Message $msg -Title 'Откат' -Warning)) { return }
    $script:TwUi.Running = $true
    Update-TweakSelection
    Start-BgTask -Name ('Откат: ' + $cat) -Vars @{ U = $undo } -Script { Invoke-PluginBatch -Plugins $U -RestorePoint $false -Title 'Откат' } -OnDone {
        $script:TwUi.Running = $false
        Initialize-TweakList
        Update-TweakStates
    } | Out-Null
}

# --- Что меняет твик ---

function Show-TweakChanges {
    param([string]$Id)
    $r = $script:TwUi.Rows[$Id]
    if (-not $r) { return }
    $p = $r.Plugin
    $c = Get-PluginChanges -Path $p.Path
    $u = if ($p.UndoId) { Get-UndoPlugin -Id $p.Id } else { $null }
    $script:TwChanges = @{ P = $p; C = $c; U = $u }
    [void](Show-FormDialog -Title $p.Name -Width 620 -OkText 'Понятно' -OnOk { $true } -Build {
        param($f)
        $x = $script:TwChanges
        $add = {
            param($title, $items, [int]$max = 40)
            $items = @($items)
            if ($items.Count -eq 0) { return }
            [void]$f.Children.Add((New-Text -Text $title -Size 13 -Weight 'SemiBold' -Margin (0, 10, 0, 4)))
            $txt = (@($items | Select-Object -First $max | ForEach-Object { '•  ' + $_ }) -join "`n")
            if ($items.Count -gt $max) { $txt += "`n…и ещё " + ($items.Count - $max) }
            $t = New-Text -Text $txt -Size 12 -Color 'Muted' -Wrap
            $t.FontFamily = New-Object System.Windows.Media.FontFamily('Consolas, Segoe UI')
            [void]$f.Children.Add($t)
        }
        if ($x.P.Desc) { [void]$f.Children.Add((New-Text -Text $x.P.Desc -Size 13 -Wrap -Margin (0, 0, 0, 4))) }
        $c = $x.C
        & $add 'Значения реестра' $c.Values
        & $add 'Разделы реестра (значения задаются в цикле)' $c.Keys
        & $add 'Службы' $c.Services
        & $add 'Задачи планировщика' $c.Tasks
        & $add 'Приложения' $c.Apps
        & $add 'Команды Windows' $c.Commands
        $none = -not (@($c.Values).Count + @($c.Keys).Count + @($c.Services).Count + @($c.Tasks).Count + @($c.Apps).Count + @($c.Commands).Count)
        if ($none) { [void]$f.Children.Add((New-Text -Text 'По тексту скрипта не удалось перечислить изменения - посмотрите его код (кнопка рядом).' -Size 12 -Color 'Muted' -Wrap -Margin (0, 10, 0, 0))) }
        $undo = if ($x.U) { 'Откат: ' + $x.U.Name + $(if ($x.U.Desc) { ' - ' + $x.U.Desc } else { '' }) } else { 'Отката нет - это разовое действие.' }
        if ($x.U -and $c.Snapshot) { $undo += ' Перед изменением PotatoPC запоминает, как было, и откат вернёт именно это.' }
        [void]$f.Children.Add((New-Text -Text $undo -Size 12 -Color $(if ($x.U) { 'Ok' } else { 'Warn' }) -Wrap -Margin (0, 12, 0, 0)))
    })
}

# --- Набор твиков в файле: настроить другие ПК так же ---

function Export-TweakSet {
    $ui = $script:TwUi
    $sel = @($ui.Rows.Values | Where-Object { $_.Check.IsChecked } | ForEach-Object { $_.Plugin } | Sort-Object CatNum, Num)
    if ($sel.Count -eq 0) { Show-Info -Message 'Сначала отметьте твики, которые нужно сохранить (можно пресетом).' -Title 'Набор твиков'; return }
    $dlg = New-Object Microsoft.Win32.SaveFileDialog
    $dlg.Title = 'Сохранить набор твиков'
    $dlg.Filter = 'Набор PotatoPC (*.json)|*.json'
    $dlg.FileName = 'PotatoPC-набор-' + (Get-Date -Format 'yyyy-MM-dd') + '.json'
    if (-not $dlg.ShowDialog($script:Window)) { return }
    $data = [ordered]@{
        PotatoPC = 'tweaks'; Version = 1; Created = (Get-Date -Format 's'); Computer = $env:COMPUTERNAME
        Tweaks = @($sel | ForEach-Object { [ordered]@{ Id = $_.Id.Replace('\', '/'); Name = $_.Name } })
    }
    try {
        [System.IO.File]::WriteAllText($dlg.FileName, (ConvertTo-Json -InputObject $data -Depth 4), (New-Object System.Text.UTF8Encoding($false)))
        Write-Log ('Набор сохранён (' + $sel.Count + ' твиков): ' + $dlg.FileName) 'ok'
        Show-Info -Message ('Сохранено твиков: ' + $sel.Count + "`n`n" + $dlg.FileName + "`n`nНа другом ПК: «Набор» → «Загрузить набор из файла…», проверьте отметки и нажмите «Применить».") -Title 'Набор твиков'
    } catch { Show-Info -Message ('Не удалось сохранить: ' + $_.Exception.Message) -Title 'Набор твиков' -Icon 'Error' }
}

function Read-TweakSetFile {
    # Текст набора из файла или по ссылке https (для запуска с $env:POTATOPC_TWEAKS).
    param([string]$Source)
    if ($Source -match '^(?i)https://') {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        return [string](Invoke-WebRequest -Uri $Source -UseBasicParsing -TimeoutSec 30 -ErrorAction Stop).Content
    }
    if ($Source -match '^(?i)[a-z]+://') { throw 'набор по ссылке - только https' }
    return [System.IO.File]::ReadAllText($Source, [System.Text.Encoding]::UTF8)
}

function Import-TweakSet {
    # Только отмечает твики из набора - применяет человек сам, кнопкой «Применить».
    param([string]$Source = '')
    $ui = $script:TwUi
    if ($ui.Running) { Show-Info -Message 'Дождитесь, пока закончатся текущие изменения.' -Title 'Набор твиков'; return }
    if (-not $Source) {
        $dlg = New-Object Microsoft.Win32.OpenFileDialog
        $dlg.Title = 'Загрузить набор твиков'
        $dlg.Filter = 'Набор PotatoPC (*.json)|*.json|Все файлы (*.*)|*.*'
        if (-not $dlg.ShowDialog($script:Window)) { return }
        $Source = $dlg.FileName
    }
    try {
        $j = (Read-TweakSetFile -Source $Source) | ConvertFrom-Json -ErrorAction Stop
        if ([string]$j.PotatoPC -ne 'tweaks' -or $null -eq $j.Tweaks) { throw 'это не набор твиков PotatoPC' }
    } catch { Show-Info -Message ('Набор не прочитан: ' + $_.Exception.Message + "`n`n" + $Source) -Title 'Набор твиков' -Icon 'Warning'; return }
    # Твик ищем по пути, а если раздел переименовали - по имени файла.
    $byFile = @{}
    foreach ($r in $ui.Rows.Values) { $byFile[$r.Plugin.FileName.ToLowerInvariant()] = $r }
    foreach ($r in $ui.Rows.Values) { $r.Check.IsChecked = $false }
    $n = 0; $missing = @(); $na = @()
    foreach ($t in @($j.Tweaks)) {
        $id = ([string]$t.Id).Replace('/', '\')
        $name = if ($t.Name) { [string]$t.Name } else { $id }
        $r = $ui.Rows[$id]
        if (-not $r) { $r = $byFile[([System.IO.Path]::GetFileName($id)).ToLowerInvariant()] }
        if (-not $r) { $missing += $name; continue }
        if (-not $r.Plugin.Applicable) { $na += $r.Plugin.Name; continue }
        $r.Check.IsChecked = $true; $n++
    }
    foreach ($k in $ui.PresetChips.Keys) { Set-ChipActive -Button $ui.PresetChips[$k] -Active $false }
    Set-TweakFilter -Filter 'all'
    Update-TweakSelection
    Write-Log ('Набор загружен: отмечено ' + $n + ' твиков. Проверьте список и нажмите «Применить».') 'ok'
    $msg = 'Отмечено твиков: ' + $n + '. Проверьте список и нажмите «Применить».'
    if ($na.Count) { $msg += "`n`nНе подходят для этого ПК:`n  • " + ($na -join "`n  • ") }
    if ($missing.Count) { $msg += "`n`nНет в этой версии PotatoPC (пропущены):`n  • " + ($missing -join "`n  • ") }
    if ($na.Count -or $missing.Count) { Show-Info -Message $msg -Title 'Набор твиков' }
}
