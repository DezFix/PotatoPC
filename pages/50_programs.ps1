# PAGE: programs
# TITLE: Программы
# ICON: box
# ORDER: 50

$script:PgUi = $null

function Build-Page_programs {
    $ui = @{ Tab = 'install'; Cat = ''; Source = 'all'; HideInst = $false; CatBtns = @{}; SrcBtns = @{}; Checks = @{}; UpdChecks = @{}; Installed = @{}; Tabs = @{}; IconTargets = (New-Object System.Collections.ArrayList); IconData = $null }
    $script:PgUi = $ui
    $ui.Search = New-TextInput -Placeholder 'Название или задача: скриншот, яркость' -Clear -Width 290
    $ui.Search.Add_TextChanged({ Update-ProgramFilter })
    $ui.Search.Add_KeyDown({ param($s, $e) if ($e.Key -eq 'Return') { Start-ProgramSearch } })
    $ab = New-ActionBar
    $ui.Bar = $ab
    $ui.ActBtn = New-Button -Text 'Установить' -Icon 'plus' -Kind Primary -OnClick { Start-ProgramAction }
    $ui.ClearBtn = New-Button -Text 'Очистить' -Kind Ghost -OnClick { Clear-ProgramSelection }
    $ui.ClearBtn.VerticalAlignment = 'Center'
    [void]$ab.Right.Children.Add($ui.ClearBtn)
    $ui.ActBtn.Margin = New-Thickness 10, 0, 0, 0
    [void]$ab.Right.Children.Add($ui.ActBtn)
    # Выбранные программы кнопками: нажал - убрал.
    [System.Windows.Controls.DockPanel]::SetDock($ab.Text, 'Left')
    $ui.Chips = New-Stack -Orientation Horizontal -Margin (14, 0, 0, 0)
    $ui.Chips.ClipToBounds = $true
    [void]$ab.Root.Child.Children.Add($ui.Chips)
    $refresh = New-Button -Text 'Обновить' -Icon 'refresh' -ToolTip 'Перечитать установленные программы и обновления' -OnClick { $script:PgUi.UpdLoaded = $false; Update-ProgramInstalled }
    $L = New-PageLayout -Title 'Программы' -Subtitle 'Отметьте нужное и нажмите «Установить»: всё поставится само, без рекламы и программ «заодно»' -HeaderRight @($ui.Search, $refresh) -ActionBar $ab.Root
    $ui.Scroll = $L.Scroll

    $tabs = New-Stack -Orientation Horizontal -Margin (0, 0, 0, 18)
    foreach ($t in @(@('install', 'Установить'), @('workshop', 'Мастерская'), @('updates', 'Обновления'))) {
        $b = New-Object System.Windows.Controls.Button
        $b.Style = $script:Window.FindResource('BtnGhost')
        $b.Tag = $t[0]; $b.Content = $t[1]; $b.FontSize = 14; $b.MinHeight = 40
        $b.BorderThickness = New-Thickness 0, 0, 0, 2
        $b.Margin = New-Thickness 0, 0, 18, 0
        $b.Add_Click({ Set-ProgramTab -Tab $this.Tag })
        [void]$tabs.Children.Add($b)
        $ui.Tabs[$t[0]] = $b
    }
    $toUn = New-Button -Text 'Удаление программ →' -Kind Ghost -OnClick { Show-Page -Id 'uninstall' }
    $toUn.VerticalAlignment = 'Center'
    [void]$tabs.Children.Add($toUn)
    [void]$L.Body.Children.Add($tabs)

    # Нет winget - предлагаем поставить его прямо отсюда.
    $mt = New-Text -Text 'winget не найден - без него не работают установка и обновление программ. PotatoPC может поставить его сам: с официального GitHub Microsoft, с проверкой подписи.' -Size 13 -Color 'Warn' -Wrap -Margin (12, 0, 16, 0)
    $mt.MaxWidth = 640
    $ui.WgBtn = New-Button -Text 'Установить winget' -Icon 'plus' -Kind Primary -OnClick { Start-WingetSetup }
    $ms = New-Object System.Windows.Controls.DockPanel
    [System.Windows.Controls.DockPanel]::SetDock($ui.WgBtn, 'Right')
    [void]$ms.Children.Add($ui.WgBtn)
    $mi = New-Icon -Name 'warn' -Size 20 -Color 'Warn'
    [System.Windows.Controls.DockPanel]::SetDock($mi, 'Left')
    [void]$ms.Children.Add($mi)
    [void]$ms.Children.Add($mt)
    $ui.Missing = New-Card -Child $ms -Padding (16, 12, 12, 12) -Margin (0, 0, 0, 16) -Background 'WarnDim' -Border '#5A4A1A'
    $ui.Missing.Visibility = 'Collapsed'
    [void]$L.Body.Children.Add($ui.Missing)

    # Вкладка «Установить»: слева категории, справа карточки
    $cat = Get-AppCatalog
    $ui.Catalog = $cat
    $ui.CatPanels = @()
    $ui.InstallPane = New-Object System.Windows.Controls.Grid
    $c1 = New-Object System.Windows.Controls.ColumnDefinition; $c1.Width = 'Auto'
    [void]$ui.InstallPane.ColumnDefinitions.Add($c1)
    [void]$ui.InstallPane.ColumnDefinitions.Add((New-Object System.Windows.Controls.ColumnDefinition))
    $ui.Rail = New-Stack -Margin (0, 0, 16, 0)
    $ui.Rail.Width = 190
    $ui.Rail.VerticalAlignment = 'Top'
    $ui.Rail.RenderTransform = New-Object System.Windows.Media.TranslateTransform
    foreach ($cname in @('*', '') + @($cat.Categories.Keys)) { [void]$ui.Rail.Children.Add((New-ProgramCatButton -Name $cname)) }
    [void]$ui.InstallPane.Children.Add($ui.Rail)
    $ui.Scroll.Add_ScrollChanged({ Update-ProgramRail })
    $ui.Scroll.Add_SizeChanged({ Update-ProgramRail; Update-ProgramChips })

    $main = New-Stack
    [System.Windows.Controls.Grid]::SetColumn($main, 1)
    $src = New-Object System.Windows.Controls.WrapPanel
    $src.Margin = New-Thickness 0, 0, 0, 8
    foreach ($x in @(@('all', 'Все источники', 'Весь каталог'), @('github', 'Только GitHub', 'Программы, которые скачиваются с официальной страницы на GitHub'), @('winget', 'Только winget', 'Остальные программы: winget скачивает их с сайтов разработчиков'))) {
        $b = New-Button -Text $x[1] -Kind Chip -Tag $x[0] -ToolTip $x[2] -OnClick { $script:PgUi.Source = [string]$this.Tag; Clear-ProgramSearch; Update-ProgramFilter }
        $ui.SrcBtns[$x[0]] = $b
        [void]$src.Children.Add($b)
    }
    $ui.HideBtn = New-Button -Text 'Скрыть установленные' -Kind Chip -OnClick { $script:PgUi.HideInst = -not $script:PgUi.HideInst; Update-ProgramFilter }
    $ui.HideBtn.Margin = New-Thickness 12, 0, 0, 8
    [void]$src.Children.Add($ui.HideBtn)
    [void]$main.Children.Add($src)
    foreach ($cname in $cat.Categories.Keys) {
        $hdr = New-Text -Text $cname -Size 15 -Weight 'SemiBold' -Margin (0, 2, 0, 10)
        $tiles = @()
        foreach ($a in $cat.Categories[$cname]) { $tiles += New-ProgramTile -App $a -Category $cname }
        $grid = New-Grid -Columns 3 -Items $tiles -Gap 10
        # Узкое окно - меньше колонок, широкое - больше.
        $grid.Add_SizeChanged({
            $n = [int][Math]::Max(1, [Math]::Min(6, [Math]::Floor($this.ActualWidth / 235)))
            if ($this.Columns -ne $n) { $this.Columns = $n }
        })
        $panel = New-Stack -Margin (0, 0, 0, 8) -Children @($hdr, $grid)
        [void]$main.Children.Add($panel)
        $ui.CatPanels += @{ Panel = $panel; Name = $cname }
    }
    $ui.NoneText = New-Text -Text '' -Size 14 -Color 'Muted' -Wrap -Margin (0, 6, 0, 14)
    $ui.NoneText.Visibility = 'Collapsed'
    [void]$main.Children.Add($ui.NoneText)
    $ui.SearchPane = New-Section -Title 'Найдено в winget'
    $ui.SearchPane.Root.Visibility = 'Collapsed'
    [void]$main.Children.Add($ui.SearchPane.Root)
    $ui.GhPane = New-Section -Title 'Найдено на GitHub'
    $ui.GhPane.Root.Visibility = 'Collapsed'
    [void]$main.Children.Add($ui.GhPane.Root)
    $ui.SearchBtn = New-Button -Text 'Искать' -Icon 'search' -OnClick { Start-ProgramSearch }
    $ui.SearchBtn.HorizontalAlignment = 'Left'
    [void]$main.Children.Add($ui.SearchBtn)
    [void]$ui.InstallPane.Children.Add($main)
    [void]$L.Body.Children.Add($ui.InstallPane)

    # Вкладка «Мастерская»: наши установщики (Office, компоненты Windows и то, что добавится потом)
    $ui.Workshop = @{}
    $ui.WorkshopPane = New-WorkshopSection
    $ui.WorkshopPane.Visibility = 'Collapsed'
    [void]$L.Body.Children.Add($ui.WorkshopPane)

    # Вкладка «Обновления»
    $ui.UpdPane = New-Section -Title 'Доступные обновления'
    $ui.UpdPane.Root.Visibility = 'Collapsed'
    [void]$L.Body.Children.Add($ui.UpdPane.Root)
    # Вкладка «Установленные»
    $ui.InstPane = New-Section -Title 'Установленные программы (известные winget)'
    $ui.InstPane.Root.Visibility = 'Collapsed'
    [void]$L.Body.Children.Add($ui.InstPane.Root)

    $script:PgUi = $ui
    Update-ProgramFilter
    Set-ProgramTab -Tab 'install'
    return $L.Root
}

function New-ProgramCatButton {
    # Строка списка категорий: название и сколько программ. '' - весь каталог, '*' - «Избранное автора».
    param([string]$Name)
    $n = New-Text -Text '' -Size 12 -Color 'Muted' -Margin (8, 0, 0, 0)
    [System.Windows.Controls.DockPanel]::SetDock($n, 'Right')
    $t = New-Object System.Windows.Controls.TextBlock
    $t.Text = switch ($Name) { '*' { '★ Избранное автора' } '' { 'Все программы' } default { $Name } }
    $t.TextTrimming = 'CharacterEllipsis'; $t.VerticalAlignment = 'Center'
    $dp = New-Object System.Windows.Controls.DockPanel
    [void]$dp.Children.Add($n); [void]$dp.Children.Add($t)
    $b = New-Object System.Windows.Controls.Button
    $b.Style = $script:Window.FindResource('BtnNav')
    $b.MinHeight = 34; $b.FontSize = 13; $b.Tag = $Name; $b.Content = $dp
    $b.Add_Click({
        $ui = $script:PgUi
        $ui.Cat = [string]$this.Tag
        if ($ui.Search.Text) { $ui.Search.Text = '' }   # сам вызовет Update-ProgramFilter
        Update-ProgramFilter
        $ui.Scroll.ScrollToTop()
    })
    $script:PgUi.CatBtns[$Name] = @{ Button = $b; Count = $n }
    return $b
}

function Update-ProgramRail {
    # Список категорий остаётся на виду, пока карточки прокручиваются.
    $ui = $script:PgUi
    if (-not $ui -or -not $ui.Rail -or $ui.InstallPane.Visibility -ne 'Visible') { return }
    try {
        $top = $ui.InstallPane.TranslatePoint((New-Object System.Windows.Point 0, 0), $ui.Scroll.Content).Y + $ui.Scroll.Content.Margin.Top
        $h = $ui.Rail.ActualHeight
        # Список выше окна - сначала даём докрутить его до конца.
        $over = [Math]::Max(0, $h + 24 - $ui.Scroll.ViewportHeight)
        $y = $ui.Scroll.VerticalOffset - $top + 12 - $over
        $ui.Rail.RenderTransform.Y = [Math]::Max(0, [Math]::Min($y, [Math]::Max(0, $ui.InstallPane.ActualHeight - $h)))
    } catch {}
}

function New-ProgramTile {
    param($App, [string]$Category = '')
    $chk = New-CheckBox -Tag $App.Id -OnChange { Update-ProgramTile -Id ([string]$this.Tag); Update-ProgramSelection }
    $chk.VerticalAlignment = 'Top'
    [System.Windows.Controls.DockPanel]::SetDock($chk, 'Right')
    $ic = New-AppIcon -Name $App.Name -Size 34
    $ic.Margin = New-Thickness 0, 0, 12, 0
    $ic.VerticalAlignment = 'Top'
    [System.Windows.Controls.DockPanel]::SetDock($ic, 'Left')
    $desc = New-Text -Text $App.Desc -Size 12 -Color 'Muted' -Wrap -Margin (0, 2, 0, 0)
    $state = New-Text -Text '' -Size 11 -Color 'Ok' -Weight 'SemiBold'
    $marks = New-Stack -Orientation Horizontal -Margin (0, 6, 0, 0)
    $bd = if ($App.Repo) { New-Badge 'GitHub' 'info' } else { New-Badge 'winget' 'muted' }
    $bd.Margin = New-Thickness 0, 0, 8, 0
    [void]$marks.Children.Add($bd); [void]$marks.Children.Add($state)
    $sp = New-Stack -Children @((New-Text -Text $App.Name -Size 14 -Weight 'SemiBold'), $desc, $marks)
    $g = New-Object System.Windows.Controls.DockPanel
    [void]$g.Children.Add($ic); [void]$g.Children.Add($chk); [void]$g.Children.Add($sp)
    $card = New-Card -Child $g -Padding (12, 10, 10, 10) -Background 'Panel'
    $from = if ($App.Id -like 'gh:*') { 'Ставится из релиза GitHub: ' + $App.Repo } elseif ($App.Repo) { 'winget: ' + $App.Id + "`nСкачивается с GitHub: " + $App.Repo } else { 'winget: ' + $App.Id }
    if ($App.Portable) { $from += "`nРаботает без установки, ярлык появится в меню «Пуск»" }
    $card.ToolTip = $App.Name + "`n" + $App.Desc + "`n`n" + $from
    $card.Cursor = 'Hand'
    $card.Tag = $chk
    $card.Add_MouseLeftButtonUp({ if ($this.Tag.IsEnabled) { $this.Tag.IsChecked = -not $this.Tag.IsChecked } })
    $hay = ($App.Name + ' ' + $App.Id + ' ' + $App.Desc + ' ' + $Category).ToLowerInvariant().Replace('ё', 'е')
    $script:PgUi.Checks[$App.Id] = @{ Check = $chk; State = $state; App = $App; Card = $card; Cat = $Category; Hay = $hay }
    Register-ProgramIcon -Icon $ic -Id $App.Id -Name $App.Name
    return $card
}

function Update-ProgramTile {
    # Отмеченная карточка подсвечена.
    param([string]$Id)
    $c = $script:PgUi.Checks[$Id]
    if (-not $c -or $c.Search) { return }
    $on = [bool]$c.Check.IsChecked
    $c.Card.BorderBrush = Get-Brush $(if ($on) { 'Accent' } else { 'Line' })
    $c.Card.Background = Get-Brush $(if ($on) { 'AccentDim' } else { 'Panel' })
}

function Set-ProgramTab {
    param([string]$Tab)
    $ui = $script:PgUi
    $ui.Tab = $Tab
    foreach ($k in $ui.Tabs.Keys) {
        $b = $ui.Tabs[$k]
        $on = ($k -eq $Tab)
        $b.BorderBrush = if ($on) { Get-Brush 'Accent' } else { [System.Windows.Media.Brushes]::Transparent }
        $b.Foreground = if ($on) { Get-Brush 'Text' } else { Get-Brush 'Muted' }
    }
    $ui.InstallPane.Visibility = if ($Tab -eq 'install') { 'Visible' } else { 'Collapsed' }
    $ui.WorkshopPane.Visibility = if ($Tab -eq 'workshop') { 'Visible' } else { 'Collapsed' }
    $ui.UpdPane.Root.Visibility = if ($Tab -eq 'updates') { 'Visible' } else { 'Collapsed' }
    $ui.InstPane.Root.Visibility = if ($Tab -eq 'installed') { 'Visible' } else { 'Collapsed' }
    $ui.Search.Visibility = if ($Tab -eq 'install') { 'Visible' } else { 'Collapsed' }
    # В «Мастерской» у каждой карточки своя кнопка - общая панель внизу не нужна.
    $ui.Bar.Root.Visibility = if ($Tab -eq 'installed' -or $Tab -eq 'workshop') { 'Collapsed' } else { 'Visible' }
    if ($Tab -eq 'updates' -and -not $ui.UpdLoaded) { Update-ProgramUpdates }
    Update-ProgramSelection
}

function Show-Page_programs {
    param($Arg)
    # Программу могли удалить и мимо PotatoPC (Параметры Windows) - список старше минуты перечитываем.
    $ui = $script:PgUi
    if (-not $ui.InstLoaded -or -not $ui.InstAt -or ((Get-Date) - $ui.InstAt).TotalSeconds -gt 60) { Update-ProgramInstalled }
    if (-not $script:PgUi.IconsStarted) { Start-ProgramIcons }
    Update-WorkshopState
}

# --- «Мастерская Potato»: свои установщики (core\Workshop.ps1) ---

function New-WorkshopSection {
    $ui = $script:PgUi
    $hdr = New-Object System.Windows.Controls.TextBlock
    $hdr.FontSize = 16; $hdr.FontWeight = 'Bold'; $hdr.Foreground = Get-Brush 'Text'; $hdr.VerticalAlignment = 'Bottom'
    $hdr.Inlines.Add((New-Object System.Windows.Documents.Run 'Мастерская '))
    $acc = New-Object System.Windows.Documents.Run 'Potato'; $acc.Foreground = Get-Brush 'Accent'
    $hdr.Inlines.Add($acc)
    $sub = New-Text -Text 'наши установщики - для того, что winget не умеет ставить правильно' -Size 12 -Color 'Muted' -Margin (10, 0, 0, 2)
    $sub.VerticalAlignment = 'Bottom'
    $top = New-Stack -Orientation Horizontal -Margin (0, 0, 0, 10) -Children @($hdr, $sub)

    # Сетка 2 колонки, по карточке в клетке; в конце - место под будущие установщики.
    $cols = 2
    $g = New-Object System.Windows.Controls.Grid
    foreach ($i in 1..$cols) { [void]$g.ColumnDefinitions.Add((New-Object System.Windows.Controls.ColumnDefinition)) }
    $row = 0; $col = 0
    $cells = @()
    foreach ($it in (Get-WorkshopItems)) {
        $cells += @{ El = (New-WorkshopCard -Item $it); Row = $row; Col = $col; Span = 1 }
        $col++
        if ($col -ge $cols) { $row++; $col = 0 }
    }
    $ph = New-Object System.Windows.Controls.Grid
    $ph.MinHeight = 76
    $rect = New-Object System.Windows.Shapes.Rectangle
    $rect.Stroke = Get-Brush 'Line'; $rect.StrokeThickness = 1; $rect.RadiusX = 12; $rect.RadiusY = 12
    $rect.StrokeDashArray = New-Object System.Windows.Media.DoubleCollection (, [double[]]@(4, 3))
    $pt = New-Text -Text 'Здесь будут другие наши установщики' -Size 12 -Color 'Muted' -Wrap
    $pt.HorizontalAlignment = 'Center'; $pt.TextAlignment = 'Center'; $pt.Margin = New-Thickness 12
    [void]$ph.Children.Add($rect); [void]$ph.Children.Add($pt)
    $cells += @{ El = $ph; Row = $row; Col = $col; Span = ($cols - $col) }
    foreach ($i in 0..$row) { [void]$g.RowDefinitions.Add((New-Object System.Windows.Controls.RowDefinition)) }
    foreach ($c in $cells) {
        [System.Windows.Controls.Grid]::SetRow($c.El, $c.Row)
        [System.Windows.Controls.Grid]::SetColumn($c.El, $c.Col)
        [System.Windows.Controls.Grid]::SetColumnSpan($c.El, $c.Span)
        $c.El.Margin = New-Thickness 0, 0, $(if ($c.Col + $c.Span -lt $cols) { 10 } else { 0 }), 10
        [void]$g.Children.Add($c.El)
    }
    return (New-Stack -Margin (0, 0, 0, 14) -Children @($top, $g))
}

function New-WorkshopCard {
    param($Item)
    $ui = $script:PgUi
    $ic = New-AppIcon -Name $Item.Name -Size 44
    $ic.Margin = New-Thickness 0, 0, 16, 0
    [System.Windows.Controls.DockPanel]::SetDock($ic, 'Left')
    if ($Item.ShellIcon) {
        # Значок из системного файла Windows - догружается в фоне.
        Start-BgTask -Name 'Значок мастерской' -Silent -Vars @{ S = $Item.ShellIcon } -Context $ic -Script { return @{ Png = (Get-ShellIconPng -File (Join-Path $env:WINDIR ('System32\' + $S[0])) -Index $S[1] -Size 48) } } -OnDone { param($r, $err, $job) if ($r -and $r.Png) { [void](Set-AppIconPng -Icon $job.Context -Png ([byte[]]$r.Png)) } } | Out-Null
    } else { Register-ProgramIcon -Icon $ic -Id $Item.Id -Name $Item.Name }
    $state = New-Text -Text $Item.Size -Size 12 -Color 'Muted' -Margin (0, 0, 16, 0)
    $btnText = if ($Item.BtnText) { $Item.BtnText } else { 'Настроить и установить' }
    $btn = New-Button -Text $btnText -Kind Primary -Tag $Item.Id -OnClick { Start-WorkshopItem -Id ([string]$this.Tag) }
    $rp = New-Stack -Orientation Horizontal -Children @($state, $btn)
    $rp.VerticalAlignment = 'Center'
    [System.Windows.Controls.DockPanel]::SetDock($rp, 'Right')
    $title = New-Stack -Orientation Horizontal -Children @((New-Text -Text $Item.Name -Size 16 -Weight 'SemiBold'))
    if ($Item.Badge) { $bd = New-Badge $Item.Badge 'info'; $bd.Margin = New-Thickness 10, 0, 0, 0; [void]$title.Children.Add($bd) }
    $main = New-Stack -Children @($title, (New-Text -Text $Item.Desc -Size 12 -Color 'Muted' -Wrap -Margin (0, 4, 0, 0)))
    $main.VerticalAlignment = 'Center'
    $dp = New-Object System.Windows.Controls.DockPanel
    [void]$dp.Children.Add($ic); [void]$dp.Children.Add($rp); [void]$dp.Children.Add($main)
    $card = New-Card -Child $dp -Padding (16, 14, 16, 14) -Background 'Card' -Border '#5A4A1A'
    $ui.Workshop[$Item.Id] = @{ Card = $card; State = $state; Btn = $btn; Item = $Item; Busy = $false }
    return $card
}

function Start-WorkshopItem {
    param([string]$Id)
    switch ($Id) {
        'potato.office' { Show-OfficeSetup }
        'potato.oldgames' { Start-OldGamesComponents }
    }
}

function Start-OldGamesComponents {
    # Установка или удаление .NET 3.5 + DirectPlay скриптами scripts\_workshop\oldgames(.undo).ps1.
    $w = $script:PgUi.Workshop['potato.oldgames']
    if ($w.Busy) { return }
    $remove = [bool]$w.Installed
    $msg = if ($remove) { 'Удалить .NET Framework 3.5 и DirectPlay?' + "`n`nСтарые игры и программы, которым они нужны, перестанут запускаться." } else { 'Установить .NET Framework 3.5 и DirectPlay?' + "`n`nСкачиваются из Центра обновления Windows, 5-15 минут." }
    if (-not (Show-Confirm -Message $msg -Title 'Мастерская' -Warning:$remove)) { return }
    $path = Join-Path $ScriptsFolder ('_workshop\oldgames' + $(if ($remove) { '.undo' } else { '' }) + '.ps1')
    $h = Read-PluginHeader -Path $path
    $p = [pscustomobject]@{ Path = $path; Name = [string]$h['NAME']; Timeout = $(if ([string]$h['TIMEOUT'] -match '^\d+$') { [int]$h['TIMEOUT'] } else { 1200 }) }
    $w.Busy = $true; $w.Btn.IsEnabled = $false
    Set-ButtonText -Button $w.Btn -Text $(if ($remove) { 'Удаляется…' } else { 'Устанавливается…' })
    $w.State.Text = 'идёт, 5-15 минут'; $w.State.Foreground = Get-Brush 'Accent'
    Start-BgTask -Name $p.Name -Vars @{ P = $p; Rm = $remove } -Script {
        $ok = Invoke-Plugin -Plugin $P
        Add-History -Kind 'app' -Name $(if ($Rm) { 'Удалены компоненты для старых игр (.NET 3.5, DirectPlay)' } else { 'Установлены компоненты для старых игр (.NET 3.5, DirectPlay)' }) -Result $(if ($ok) { 'ok' } else { 'fail' })
        return $ok
    } -OnDone {
        param($ok)
        $w = $script:PgUi.Workshop['potato.oldgames']
        $w.Busy = $false; $w.Btn.IsEnabled = $true
        Update-WorkshopState
        if (-not $ok) { Show-Info -Message 'Не получилось - подробности в журнале внизу окна. Частая причина: нет интернета или выключен Центр обновления (его можно вернуть на вкладке «Ремонт»).' -Title 'Мастерская' -Icon 'Warning' }
    } | Out-Null
}

function Update-WorkshopState {
    # Что из «Мастерской» уже стоит (реестр - быстро, но в фоне, чтобы не тормозить вкладку).
    Start-BgTask -Name 'Мастерская: что установлено' -Silent -Script {
        $old = $false
        try {
            $nf = Test-Reg 'HKLM:\SOFTWARE\Microsoft\NET Framework Setup\NDP\v3.5' 'Install' 1
            $dp = [string](Get-WindowsOptionalFeature -Online -FeatureName DirectPlay -ErrorAction Stop).State -eq 'Enabled'
            $old = $nf -and $dp
        } catch {}
        return @{ Office = (Get-OfficeState); OldGames = $old }
    } -OnDone {
        param($r)
        $ui = $script:PgUi
        if (-not $r -or -not $ui) { return }
        $g = $ui.Workshop['potato.oldgames']
        if ($g -and -not $g.Busy) {
            $g.Installed = [bool]$r.OldGames
            $g.State.Text = if ($g.Installed) { 'Установлено' } else { $g.Item.Size }
            $g.State.Foreground = Get-Brush $(if ($g.Installed) { 'Ok' } else { 'Muted' })
            Set-ButtonText -Button $g.Btn -Text $(if ($g.Installed) { 'Удалить' } else { 'Установить' })
        }
        if (-not $ui.Workshop.ContainsKey('potato.office')) { return }
        $w = $ui.Workshop['potato.office']
        if ($w.Busy) { return }
        $st = $r.Office
        if ($st -and $st.C2R) {
            $w.State.Text = 'Установлено: ' + ((@($st.Products) | ForEach-Object { Get-OfficeProductTitle $_ }) -join ', ')
            $w.State.Foreground = Get-Brush 'Ok'
        } else {
            $w.State.Text = $w.Item.Size
            $w.State.Foreground = Get-Brush 'Muted'
        }
    } | Out-Null
}

function Show-OfficeSetup {
    $ui = $script:PgUi
    if ($ui.Workshop['potato.office'].Busy) { return }
    $is64 = [Environment]::Is64BitOperatingSystem
    $script:OfcDlg = @{ Edition = 'std2024'; Bits = $(if ($is64) { '64' } else { '32' }); Is64 = $is64; St = (Get-OfficeState); Cards = @{}; Langs = @(); Apps = @{}; Key = $null; BitBtns = @{}; Opt = $null }
    $ok = Show-FormDialog -Title 'Установка Microsoft Office' -Width 740 -OkText 'Установить Office' -Build {
        param($f)
        $d = $script:OfcDlg
        [void]$f.Children.Add((New-Text -Text 'Скачивается с серверов Microsoft (officecdn.microsoft.com). После установки временные файлы удаляются.' -Size 12 -Color 'Muted' -Wrap -Margin (0, 0, 0, 4)))

        [void]$f.Children.Add((New-Text -Text 'РЕДАКЦИЯ' -Size 12 -Color 'Muted' -Weight 'SemiBold' -Margin (0, 14, 0, 8)))
        $eds = @()
        $all = Get-OfficeEditions
        foreach ($k in $all.Keys) {
            $e = $all[$k]
            $r = New-Object System.Windows.Controls.RadioButton
            $r.Style = $script:Window.FindResource('Radio')
            $r.GroupName = 'ofced'; $r.Tag = $k; $r.IsChecked = ($k -eq $d.Edition)
            $r.Content = New-Stack -Children @((New-Text -Text $e.Title -Size 14 -Weight 'SemiBold'), (New-Text -Text $e.Sub -Size 12 -Color 'Muted' -Wrap -Margin (0, 3, 0, 0)))
            $r.Add_Checked({ $script:OfcDlg.Edition = [string]$this.Tag; Update-OfficeDialog })
            # Стиль Radio сам рисует карточку и подсвечивает выбранную.
            $d.Cards[$k] = $r
            $eds += $r
        }
        [void]$f.Children.Add((New-Grid -Columns 3 -Items $eds -Gap 10))

        [void]$f.Children.Add((New-Text -Text 'ЯЗЫКИ' -Size 12 -Color 'Muted' -Weight 'SemiBold' -Margin (0, 6, 0, 8)))
        $os = Get-OsOfficeLanguage
        $names = Get-OfficeLanguages
        $order = @(); if ($os) { $order += $os }; foreach ($c in $names.Keys) { if ($order -notcontains $c) { $order += $c } }
        $ls = New-Stack -Orientation Horizontal
        foreach ($c in $order) {
            $on = ($c -eq $os) -or ($c -eq 'en-us') -or (-not $os -and $c -eq 'ru-ru')
            $cb = New-CheckBox -Text ($names[$c] + $(if ($c -eq $os) { ' · как в Windows' } else { '' })) -Checked $on -Tag $c
            $cb.Margin = New-Thickness 0, 0, 22, 0
            $d.Langs += $cb
            [void]$ls.Children.Add($cb)
        }
        [void]$f.Children.Add($ls)
        [void]$f.Children.Add((New-Text -Text 'Первый отмеченный язык будет языком интерфейса, остальные - для проверки орфографии.' -Size 12 -Color 'Muted' -Wrap -Margin (0, 8, 0, 0)))

        [void]$f.Children.Add((New-Text -Text 'ПРИЛОЖЕНИЯ' -Size 12 -Color 'Muted' -Weight 'SemiBold' -Margin (0, 16, 0, 8)))
        $apps = @()
        $an = Get-OfficeApps
        foreach ($a in $an.Keys) {
            $cb = New-CheckBox -Text $an[$a] -Checked ($a -in @('Word', 'Excel', 'PowerPoint', 'Outlook')) -Tag $a
            $d.Apps[$a] = $cb
            $apps += (New-Card -Child $cb -Padding (12, 8, 12, 8) -Background 'Panel')
        }
        [void]$f.Children.Add((New-Grid -Columns 3 -Items $apps -Gap 8))

        $kg = New-Object System.Windows.Controls.Grid
        [void]$kg.ColumnDefinitions.Add((New-Object System.Windows.Controls.ColumnDefinition))
        $c2 = New-Object System.Windows.Controls.ColumnDefinition; $c2.Width = 'Auto'; [void]$kg.ColumnDefinitions.Add($c2)
        $d.Key = New-TextInput -Placeholder 'XXXXX-XXXXX-XXXXX-XXXXX-XXXXX'
        $d.KeyField = New-Field -Label 'Ключ продукта · необязательно' -Control $d.Key -Margin (0, 0, 16, 0)
        [void]$kg.Children.Add($d.KeyField)
        $bs = New-Stack -Orientation Horizontal
        foreach ($b in @('64', '32')) {
            $bb = New-Button -Text ($b + ' бит') -Kind Chip -Tag $b -OnClick { $script:OfcDlg.Bits = [string]$this.Tag; Update-OfficeDialog }
            $bb.Margin = New-Thickness 0, 0, 6, 0
            if ($b -eq '64' -and -not $d.Is64) { $bb.IsEnabled = $false }
            $d.BitBtns[$b] = $bb
            [void]$bs.Children.Add($bb)
        }
        $bf = New-Field -Label 'Разрядность' -Control $bs -Margin (0, 0, 0, 0)
        $bf.VerticalAlignment = 'Bottom'
        [System.Windows.Controls.Grid]::SetColumn($bf, 1)
        [void]$kg.Children.Add($bf)
        $kg.Margin = New-Thickness 0, 8, 0, 0
        [void]$f.Children.Add($kg)
        $d.KeyHint = New-Text -Text '' -Size 12 -Color 'Muted' -Wrap -Margin (0, 8, 0, 12)
        [void]$f.Children.Add($d.KeyHint)

        $d.Warn = New-Hint -Text '' -Kind 'warn' -Margin (0, 0, 0, 8)
        $d.Info = New-Hint -Text '' -Kind 'info' -Margin (0, 0, 0, 8)
        [void]$f.Children.Add($d.Warn); [void]$f.Children.Add($d.Info)
        [void]$f.Children.Add((New-Text -Text '≈ 3 ГБ скачивания · 15-30 минут' -Size 12 -Color 'Muted' -Margin (0, 4, 0, 4)))
        Update-OfficeDialog
    } -OnOk {
        param($f)
        $d = $script:OfcDlg
        $langs = @($d.Langs | Where-Object { $_.IsChecked } | ForEach-Object { [string]$_.Tag })
        if ($langs.Count -eq 0) { return 'Выберите хотя бы один язык.' }
        $apps = @($d.Apps.Keys | Where-Object { $d.Apps[$_].IsChecked -and $d.Apps[$_].IsEnabled })
        if ($apps.Count -eq 0) { return 'Выберите хотя бы одно приложение.' }
        $ed = (Get-OfficeEditions)[$d.Edition]
        $key = ''
        if ($ed.Key) {
            $key = ([string]$d.Key.Text).Trim().ToUpperInvariant() -replace '\s', ''
            if ($key -and -not (Test-OfficeKey $key)) { return 'Ключ должен выглядеть так: XXXXX-XXXXX-XXXXX-XXXXX-XXXXX.' }
        }
        $d.Opt = @{ Edition = $d.Edition; Langs = $langs; Apps = $apps; Key = $key; Bits = $d.Bits }
        return $true
    }
    if ($ok -and $script:OfcDlg.Opt) { Start-OfficeInstall -Opt $script:OfcDlg.Opt }
}

function Update-OfficeDialog {
    $d = $script:OfcDlg
    if (-not $d -or -not $d.KeyHint) { return }
    $ed = (Get-OfficeEditions)[$d.Edition]
    foreach ($b in $d.BitBtns.Keys) { Set-ChipActive -Button $d.BitBtns[$b] -Active ($b -eq $d.Bits) }
    $acc = $d.Apps['Access']
    $acc.IsEnabled = [bool]$ed.Access
    if (-not $ed.Access) { $acc.IsChecked = $false }
    $acc.ToolTip = if ($ed.Access) { $null } else { 'Access есть только в Pro Plus и Microsoft 365' }
    $d.KeyField.IsEnabled = [bool]$ed.Key
    $d.KeyField.Opacity = if ($ed.Key) { 1.0 } else { 0.45 }
    $d.KeyHint.Text = if ($ed.Key) { 'Без ключа Office установится и попросит активацию при первом запуске.' } else { 'Microsoft 365 активируется входом в аккаунт Microsoft с подпиской - ключ не нужен.' }
    $st = $d.St
    $warn = @(); $info = ''
    if (@($st.Msi).Count) { $warn += ('Найден ' + (@($st.Msi) -join ', ') + '.') }
    if ($st.C2R) {
        $t = (@($st.Products) | ForEach-Object { Get-OfficeProductTitle $_ }) -join ', '
        if (@($st.Products) -contains $ed.Product) { $info = 'Уже установлен ' + $t + '. Установка изменит языки и состав приложений.' }
        else { $warn += ('Установлен ' + $t + '.') }
    }
    $d.Warn.Visibility = if ($warn.Count) { 'Visible' } else { 'Collapsed' }
    if ($warn.Count) { $d.Warn.Child.Children[1].Text = (($warn -join ' ') + ' Перед установкой он будет удалён - две версии Office вместе не работают. Документы и настройки не пострадают.') }
    $d.Info.Visibility = if ($info) { 'Visible' } else { 'Collapsed' }
    if ($info) { $d.Info.Child.Children[1].Text = $info }
}

function Start-OfficeInstall {
    param([hashtable]$Opt)
    $w = $script:PgUi.Workshop['potato.office']
    $w.Busy = $true
    $w.Btn.IsEnabled = $false
    Set-ButtonText -Button $w.Btn -Text 'Устанавливается…'
    $w.State.Text = 'Скачивание и установка, 15-30 минут'
    $w.State.Foreground = Get-Brush 'Accent'
    Start-BgTask -Name 'Установка Microsoft Office' -Vars @{ Opt = $Opt } -Script { Install-OfficeOdt -Opt $Opt } -OnDone {
        param($r)
        $w = $script:PgUi.Workshop['potato.office']
        $w.Busy = $false
        $w.Btn.IsEnabled = $true
        Set-ButtonText -Button $w.Btn -Text 'Настроить и установить'
        Update-WorkshopState
        if ($script:UnUi) { $script:UnUi.Loaded = $false }
        if ($r -and $r.Ok) { Show-Info ($r.Title + ' установлен.') }
        elseif ($r -and $r.Why -ne 'отменено') { Show-Info -Message ("Office не установился:`n" + $r.Why + "`n`nПодробности в журнале.") -Icon 'Warning' }
    } | Out-Null
}

function Start-ProgramIcons {
    # Настоящие значки вместо квадратов с буквой: каталог - с сайта программы (один раз, потом из data\icons),
    # остальное - из exe установленных программ.
    $ui = $script:PgUi
    $ui.IconsStarted = $true
    $apps = @()
    foreach ($cn in $ui.Catalog.Categories.Keys) { foreach ($a in $ui.Catalog.Categories[$cn]) { $apps += @{ Id = $a.Id; Site = $a.Site } } }
    foreach ($a in (Get-WorkshopItems)) { $apps += @{ Id = $a.Id; Site = $a.Site } }
    Start-BgTask -Name 'Значки программ' -Silent -Vars @{ Apps = $apps } -Script {
        $byName = @{}; $byId = @{}
        try { $byName = Get-ProgramIconIndex } catch {}
        try { $byId = Get-CatalogIcons -Apps $Apps } catch {}
        return @{ ById = $byId; ByName = $byName }
    } -OnDone {
        param($r)
        $ui = $script:PgUi
        if (-not $r) { $ui.IconsStarted = $false; return }
        $ui.IconData = $r
        foreach ($t in @($ui.IconTargets)) { Set-ProgramIcon -Target $t }
    } | Out-Null
}

function Register-ProgramIcon {
    param($Icon, [string]$Id, [string]$Name)
    $ui = $script:PgUi
    $t = @{ Icon = $Icon; Id = $Id; Name = $Name }
    [void]$ui.IconTargets.Add($t)
    if ($ui.IconData) { Set-ProgramIcon -Target $t }
}

function Set-ProgramIcon {
    param($Target)
    $d = $script:PgUi.IconData
    if (-not $d) { return }
    $png = $null
    if ($Target.Id -and $d.ById -and $d.ById.ContainsKey($Target.Id)) { $png = $d.ById[$Target.Id] }
    if (-not $png -and $d.ByName) { $png = Find-ProgramIconByName -Index $d.ByName -Names @($Target.Name, $Target.Id, (([string]$Target.Id) -split '\.')[-1]) }
    if ($png) { [void](Set-AppIconPng -Icon $Target.Icon -Png $png) }
}

function Update-ProgramInstalled {
    $ui = $script:PgUi
    $ui.InstLoaded = $true
    $ui.InstAt = Get-Date
    $ui.InstPane.Body.Children.Clear()
    [void]$ui.InstPane.Body.Children.Add((New-Placeholder 'Спрашиваю winget…'))
    $gh = @()
    foreach ($cn in $ui.Catalog.Categories.Keys) { foreach ($a in $ui.Catalog.Categories[$cn]) { if ($a.Id -like 'gh:*') { $gh += $a } } }
    Start-BgTask -Name 'Список программ' -Vars @{ GhApps = $gh } -Script {
        $g = @{}
        try { $g = Get-GitHubInstalled -Apps $GhApps } catch {}
        $r = Get-WingetInstalled
        if ($null -eq $r) { return @{ Missing = $true; Gh = $g } }
        return @{ List = @($r); Gh = $g }
    } -OnDone {
        param($r)
        $ui = $script:PgUi
        $ui.InstPane.Body.Children.Clear()
        Clear-ProgramIconTargets -Kind 'inst'
        if (-not $r -or $r.Missing) {
            $ui.Missing.Visibility = 'Visible'; $ui.InstLoaded = $false
            if ($r) { $ui.Installed = $r.Gh; Update-ProgramStates }
            return
        }
        # winget нашёлся (например, его поставили через Store) - баннер «не найден» больше не нужен.
        $ui.Missing.Visibility = 'Collapsed'
        $ui.Installed = @{}
        foreach ($p in $r.List) { $ui.Installed[$p.Id] = $p.Version }
        foreach ($k in $r.Gh.Keys) { $ui.Installed[$k] = $r.Gh[$k] }
        Update-ProgramStates
        $names = @{}
        foreach ($cn in $ui.Catalog.Categories.Keys) { foreach ($a in $ui.Catalog.Categories[$cn]) { $names[$a.Id] = $a.Name } }
        foreach ($p in @($r.List | Sort-Object { if ($names[$_.Id]) { $names[$_.Id] } else { $_.Id } })) {
            $nm = if ($names[$p.Id]) { $names[$p.Id] } else { ($p.Id -split '\.')[-1] }
            $un = New-Button -Text 'Удалить' -Kind SmallDanger -Tag $p.Id -OnClick {
                $id = [string]$this.Tag
                if (-not (Show-Confirm -Message ('Удалить программу ' + $id + '?') -Warning)) { return }
                Start-BgTask -Name ('Удаление ' + $id) -Vars @{ Id = $id } -Script { Install-WingetPackages -Ids @($Id) -Mode uninstall } -OnDone { Update-ProgramInstalled; if ($script:UnUi) { $script:UnUi.Loaded = $false } } | Out-Null
            }
            $ic = New-AppIcon -Name $nm -Size 32
            Register-ProgramIcon -Icon $ic -Id $p.Id -Name $nm
            $ic.Tag = 'inst'
            $row = New-Row -Left $ic -Main (New-TitleBlock -Title $nm -Sub ($p.Id + '  ·  ' + $p.Version)) -Right @($un) -Padding (16, 8, 12, 8)
            [void]$ui.InstPane.Body.Children.Add($row)
        }
        $ui.InstPane.Header.Text = 'Установленные программы (известные winget) · ' + $r.List.Count
        if (-not $ui.UpdLoaded) { Update-ProgramUpdates }
    } | Out-Null
}

function Update-ProgramStates {
    # Отметки «Установлено» на карточках каталога.
    $ui = $script:PgUi
    foreach ($k in @($ui.Checks.Keys)) {
        $c = $ui.Checks[$k]
        if ($ui.Installed.ContainsKey($k)) { $c.State.Text = 'Установлено'; $c.Check.IsChecked = $false; $c.Check.IsEnabled = $false; $c.Check.Visibility = 'Collapsed' }
        elseif ($c.State.Text -eq 'Установлено') {
            # Программу удалили (здесь, на «Удалении программ» или в Windows) - карточку снова можно отметить.
            $c.State.Text = ''; $c.Check.IsEnabled = $true; $c.Check.Visibility = 'Visible'
        }
    }
    Update-ProgramFilter
}

function Update-ProgramUpdates {
    $ui = $script:PgUi
    $ui.UpdLoaded = $true
    $ui.UpdPane.Body.Children.Clear()
    [void]$ui.UpdPane.Body.Children.Add((New-Placeholder 'Проверяю обновления…'))
    Start-BgTask -Name 'Проверка обновлений программ' -Script { $r = Get-WingetUpgrades; if ($null -eq $r) { return @{ Missing = $true } }; return @{ List = @($r) } } -OnDone {
        param($r)
        $ui = $script:PgUi
        $ui.UpdPane.Body.Children.Clear()
        $ui.UpdChecks = @{}
        $ui.UpdNames = @{}
        Clear-ProgramIconTargets -Kind 'upd'
        if (-not $r -or $r.Missing) { $ui.Missing.Visibility = 'Visible'; $ui.UpdLoaded = $false; return }
        # Office обновляется сам (Click-to-Run) - winget по нему только путается в версиях.
        $r.List = @($r.List | Where-Object { $_.Id -notlike 'Microsoft.Office*' })
        if ($r.List.Count -eq 0) { [void]$ui.UpdPane.Body.Children.Add((New-Placeholder 'Все программы, которые знает winget, обновлены.')) }
        foreach ($u in $r.List) {
            $chk = New-CheckBox -Checked $true -Tag $u.Id -OnChange { Update-ProgramSelection }
            $ver = New-Text -Text ($u.Version + '  →  ' + $u.Available) -Size 12 -Color 'Muted' -Mono
            $ic = New-AppIcon -Name $u.Name -Size 30
            $ic.Tag = 'upd'
            Register-ProgramIcon -Icon $ic -Id $u.Id -Name $u.Name
            $row = New-Row -Left $chk -Main (New-Stack -Orientation Horizontal -Children @($ic, (New-TitleBlock -Title $u.Name -Sub $u.Id))) -Right @($ver) -Padding (16, 8, 16, 8)
            $row.Child.Children[1].Children[1].Margin = New-Thickness 12, 0, 0, 0
            [void]$ui.UpdPane.Body.Children.Add($row)
            $ui.UpdChecks[$u.Id] = $chk
            $ui.UpdNames[$u.Id] = [string]$u.Name
        }
        $ui.UpdPane.Header.Text = 'Доступные обновления · ' + $r.List.Count
        Set-ButtonText -Button $ui.Tabs['updates'] -Text ('Обновления · ' + $r.List.Count)
        Update-ProgramSelection
    } | Out-Null
}

function Clear-ProgramIconTargets {
    # Строки списка пересоздаются - старые квадраты больше не нужны.
    param([string]$Kind)
    $ui = $script:PgUi
    foreach ($t in @($ui.IconTargets)) { if ([string]$t.Icon.Tag -eq $Kind) { $ui.IconTargets.Remove($t) } }
}

function Test-ProgramMatch {
    # Подходит ли программа под поиск (все слова) и источник (all | github | winget).
    param($Entry, [string]$Query = '', [string]$Source = 'all')
    if ($Source -eq 'github' -and -not $Entry.App.Repo) { return $false }
    if ($Source -eq 'winget' -and $Entry.App.Repo) { return $false }
    foreach ($w in @($Query.ToLowerInvariant().Replace('ё', 'е') -split '\s+' | Where-Object { $_ })) { if (-not $Entry.Hay.Contains($w)) { return $false } }
    return $true
}

function Update-ProgramFilter {
    $ui = $script:PgUi
    if (-not $ui -or -not $ui.SearchBtn) { return }
    $q = ([string]$ui.Search.Text).Trim()
    # Поменяли запрос - старые находки из интернета убираем.
    if ($ui.SearchQ -and $q -ne $ui.SearchQ) { Clear-ProgramSearch }
    $favs = @($ui.Catalog.Favorites)
    $num = @{ '' = 0; '*' = 0 }; $shown = @{}; $total = 0
    foreach ($c in $ui.Checks.Values) {
        if ($c.Search) { continue }
        $fit = (Test-ProgramMatch -Entry $c -Query $q -Source $ui.Source) -and -not ($ui.HideInst -and $ui.Installed.ContainsKey($c.App.Id))
        $fav = $favs -contains $c.App.Id
        if ($fit -and $fav) { $num['*']++ }
        if ($fit) { $num['']++; $num[$c.Cat] = 1 + [int]$num[$c.Cat] }
        # Поиск идёт по всему каталогу, а не только по открытой категории.
        $ok = $fit -and ($q -or -not $ui.Cat -or $c.Cat -eq $ui.Cat -or ($ui.Cat -eq '*' -and $fav))
        if ($ok) { $shown[$c.Cat] = $true; $total++ }
        $c.Card.Visibility = if ($ok) { 'Visible' } else { 'Collapsed' }
    }
    foreach ($p in $ui.CatPanels) { $p.Panel.Visibility = if ($shown[$p.Name]) { 'Visible' } else { 'Collapsed' } }
    foreach ($k in $ui.CatBtns.Keys) {
        $b = $ui.CatBtns[$k]
        $on = (-not $q) -and ($k -eq $ui.Cat)
        $b.Count.Text = [string][int]$num[$k]
        $b.Button.Background = if ($on) { Get-Brush 'AccentDim' } else { [System.Windows.Media.Brushes]::Transparent }
        $b.Button.Foreground = Get-Brush $(if ($on) { 'Accent' } else { 'Text' })
        $b.Button.FontWeight = if ($on) { 'SemiBold' } else { 'Normal' }
        # Пустые категории (фильтр, поиск) не мешают; открытая, «Все программы» и «Избранное автора» видны всегда.
        $b.Button.Visibility = if ($num[$k] -or $on -or -not $k -or $k -eq '*') { 'Visible' } else { 'Collapsed' }
    }
    foreach ($k in $ui.SrcBtns.Keys) { Set-ChipActive -Button $ui.SrcBtns[$k] -Active ($k -eq $ui.Source) }
    Set-ChipActive -Button $ui.HideBtn -Active $ui.HideInst
    $ui.NoneText.Text = if ($q) { 'В каталоге такого нет - поищите в интернете.' } elseif ($ui.Cat -eq '*' -and -not $favs.Count) { 'Скоро здесь появятся программы, которые советует автор PotatoPC.' } else { 'Здесь ничего нет: измените фильтр или категорию.' }
    $ui.NoneText.Visibility = if ($total) { 'Collapsed' } else { 'Visible' }
    $where = switch ($ui.Source) { 'github' { 'на GitHub' } 'winget' { 'в winget' } default { 'в winget и на GitHub' } }
    Set-ButtonText -Button $ui.SearchBtn -Text ('Искать «' + $q + '» ' + $where + ' (Enter)')
    $ui.SearchBtn.Visibility = if ($q.Length -ge 2 -and -not $ui.SearchQ) { 'Visible' } else { 'Collapsed' }
}

function Clear-ProgramSearch {
    # Убирает найденное в интернете. Отмеченные там программы остаются выбранными.
    $ui = $script:PgUi
    $ui.SearchQ = ''
    $ui.SearchPane.Root.Visibility = 'Collapsed'
    $ui.GhPane.Root.Visibility = 'Collapsed'
    foreach ($k in @($ui.Checks.Keys)) { if ($ui.Checks[$k].Search -and -not $ui.Checks[$k].Check.IsChecked) { $ui.Checks.Remove($k) } }
}

function Start-ProgramSearch {
    # Поиск в интернете: в winget, на GitHub или сразу в обоих - смотря какой источник выбран.
    $ui = $script:PgUi
    $q = ([string]$ui.Search.Text).Trim()
    if ($q.Length -lt 2 -or $q -eq $ui.SearchQ) { return }
    Clear-ProgramSearch
    $ui.SearchQ = $q
    if ($ui.Source -ne 'github') { Start-WingetSearch -Query $q }
    if ($ui.Source -ne 'winget') { Start-GitHubSearch -Query $q }
    Update-ProgramFilter
}

function Start-WingetSearch {
    param([string]$Query)
    $ui = $script:PgUi
    $ui.SearchPane.Root.Visibility = 'Visible'
    $ui.SearchPane.Body.Children.Clear()
    [void]$ui.SearchPane.Body.Children.Add((New-Placeholder ('Ищу «' + $Query + '»…')))
    Start-BgTask -Name 'Поиск в winget' -Vars @{ Q = $Query } -Script { $r = Search-Winget -Query $Q; if ($null -eq $r) { return @{ Missing = $true } }; return @{ List = @($r) } } -Context $Query -OnDone {
        param($r, $err, $job)
        $ui = $script:PgUi
        if ([string]$job.Context -ne $ui.SearchQ) { return }   # уже ищут другое
        $ui.SearchPane.Body.Children.Clear()
        Clear-ProgramIconTargets -Kind 'search'
        if (-not $r -or $r.Missing) { [void]$ui.SearchPane.Body.Children.Add((New-Placeholder 'winget не ответил.')); if ($r) { $ui.Missing.Visibility = 'Visible' }; return }
        if ($r.List.Count -eq 0) { [void]$ui.SearchPane.Body.Children.Add((New-Placeholder 'Ничего не нашлось.')); return }
        $known = @()
        foreach ($a in $r.List) {
            $old = $ui.Checks[$a.Id]
            if ($old -and -not $old.Search) { $known += $old.App.Name; continue }
            $chk = New-CheckBox -Checked ([bool]($old -and $old.Check.IsChecked)) -Tag $a.Id -OnChange { Update-ProgramSelection }
            $inst = if ($ui.Installed.ContainsKey($a.Id)) { New-Badge 'Установлено' 'ok' } else { $null }
            if ($inst) { $chk.IsEnabled = $false; $chk.IsChecked = $false }
            $ic = New-AppIcon -Name $a.Name -Size 30
            $ic.Tag = 'search'
            Register-ProgramIcon -Icon $ic -Id $a.Id -Name $a.Name
            $tb = New-TitleBlock -Title $a.Name -Sub ($a.Id + '  ·  ' + $a.Version)
            $tb.Margin = New-Thickness 12, 0, 0, 0
            $row = New-Row -Left $chk -Main (New-Stack -Orientation Horizontal -Children @($ic, $tb)) -Right @($inst) -Padding (16, 8, 16, 8)
            [void]$ui.SearchPane.Body.Children.Add($row)
            $ui.Checks[$a.Id] = @{ Check = $chk; State = (New-Text ''); App = @{ Name = $a.Name; Id = $a.Id; Desc = ''; Repo = '' }; Card = $row; Search = $true }
        }
        if ($known.Count) { [void]$ui.SearchPane.Body.Children.Add((New-Text -Text ('Уже есть в каталоге на этой странице: ' + ($known -join ', ')) -Size 12 -Color 'Muted' -Wrap -Margin (16, 6, 16, 10))) }
        Update-ProgramSelection
    } | Out-Null
}

function Start-GitHubSearch {
    param([string]$Query)
    $ui = $script:PgUi
    $ui.GhPane.Root.Visibility = 'Visible'
    $ui.GhPane.Body.Children.Clear()
    [void]$ui.GhPane.Body.Children.Add((New-Placeholder ('Ищу «' + $Query + '»…')))
    Start-BgTask -Name 'Поиск на GitHub' -Vars @{ Q = $Query } -Script { try { return @{ List = @(Search-GitHub -Query $Q) } } catch { return @{ Why = $_.Exception.Message } } } -Context $Query -OnDone {
        param($r, $err, $job)
        $ui = $script:PgUi
        if ([string]$job.Context -ne $ui.SearchQ) { return }
        $ui.GhPane.Body.Children.Clear()
        if (-not $r -or $r.Why) { [void]$ui.GhPane.Body.Children.Add((New-Placeholder ('Не получилось: ' + $(if ($r) { $r.Why } else { 'ошибка поиска' })))); return }
        if ($r.List.Count -eq 0) { [void]$ui.GhPane.Body.Children.Add((New-Placeholder 'Ничего не нашлось.')); return }
        [void]$ui.GhPane.Body.Children.Add((New-Text -Text 'Здесь проекты всех авторов GitHub, PotatoPC их не проверял. Ставьте только то, чему доверяете.' -Size 12 -Color 'Warn' -Wrap -Margin (16, 10, 16, 8)))
        foreach ($p in $r.List) {
            $tb = New-TitleBlock -Title $p.Name -Sub ($p.Repo + '  ·  ★ ' + $p.Stars.ToString('N0') + $(if ($p.Desc) { '  ·  ' + $p.Desc } else { '' }))
            $tb.ToolTip = $p.Desc
            $open = New-Button -Text 'Страница' -Kind Small -Tag $p.Repo -OnClick { Open-Path ('https://github.com/' + [string]$this.Tag) }
            $go = New-Button -Text 'Установить' -Kind Small -Tag $p -OnClick { Start-GitHubInstall -Repo $this.Tag.Repo -Name $this.Tag.Name -Button $this }
            [void]$ui.GhPane.Body.Children.Add((New-Row -Left $null -Main $tb -Right @($open, $go) -Padding (16, 8, 12, 8)))
        }
    } | Out-Null
}

function Start-GitHubInstall {
    # Программа из поиска GitHub: сначала смотрим последний релиз и показываем, что будет скачано.
    param([string]$Repo, [string]$Name, $Button)
    if ($script:PgUi.Running) { Show-Info 'Сейчас уже идёт установка - дождитесь её конца.'; return }
    $Button.IsEnabled = $false
    Start-BgTask -Name ('Релиз ' + $Name) -Vars @{ Repo = $Repo } -Script { try { return @{ Rel = (Get-GitHubRelease -Repo $Repo) } } catch { return @{ Why = $_.Exception.Message } } } -Context @{ Repo = $Repo; Name = $Name; Button = $Button } -OnDone {
        param($r, $err, $job)
        $c = $job.Context
        $c.Button.IsEnabled = $true
        $why = if (-not $r) { 'ошибка запроса' } elseif ($r.Why -eq 'на GitHub не нашлось') { 'у проекта нет готовых релизов' } elseif ($r.Why) { $r.Why } elseif (-not $r.Rel.Asset) { 'в последнем релизе нет установщика .exe или .msi для этого ПК' } else { '' }
        if ($why) {
            if (Show-Confirm -Message ($c.Name + ': ' + $why + '.' + "`n`nОткрыть страницу проекта на GitHub?") -Title 'GitHub') { Open-Path ('https://github.com/' + $c.Repo + '/releases') }
            return
        }
        $a = $r.Rel.Asset
        $sum = if ($a.Sha256) { 'Файл будет сверен с контрольной суммой GitHub.' } else { 'GitHub не указал контрольную сумму - проверить файл после загрузки нельзя.' }
        $msg = 'Установить ' + $c.Name + ' ' + $r.Rel.Tag + '?' + "`n`nПроект: github.com/" + $c.Repo + "`nФайл: " + $a.Name + ' (' + (Format-Size $a.Size) + ')' + "`nВыпущен: " + $r.Rel.Date + "`n`n" + $sum + "`nPotatoPC эту программу не проверял, а запустится она с правами администратора."
        if (-not (Show-Confirm -Message $msg -Title 'Установка с GitHub' -Warning)) { return }
        $ui = $script:PgUi
        if ($ui.Running) { return }
        $ui.Running = $true
        Update-ProgramSelection
        Start-BgTask -Name ('Установка ' + $c.Name) -Vars @{ Repo = $c.Repo; Nm = $c.Name; Rel = $r.Rel } -Script { Install-GitHubApp -Repo $Repo -Name $Nm -Release $Rel -AllowNoHash } -Context $c.Name -OnDone {
            param($r, $err, $job)
            $script:PgUi.Running = $false
            Update-ProgramSelection
            Update-ProgramInstalled
            if ($script:UnUi) { $script:UnUi.Loaded = $false }
            $n = [string]$job.Context
            if ($r -and $r.Saved) { Show-Info ($n + ' работает без установки. Файл лежит в «Загрузках»:' + "`n" + $r.Saved) }
            elseif ($r -and $r.Ok) { Show-Info ($n + ' установлен.') }
            elseif (-not $r -or $r.Why -ne 'отменено') { Show-Info -Message ($n + ' не установился' + $(if ($r) { ': ' + $r.Why } else { '' }) + ".`n`nПодробности в журнале.") -Icon 'Warning' }
        } | Out-Null
    } | Out-Null
}

function Clear-ProgramSelection {
    $ui = $script:PgUi
    $ui.Bulk = $true
    foreach ($c in @($ui.Checks.Values)) { if ($c.Check.IsChecked) { $c.Check.IsChecked = $false } }
    $ui.Bulk = $false
    Update-ProgramSelection
}

function Update-ProgramChips {
    # Выбранное внизу окна: сколько названий помещается, остальные числом.
    $ui = $script:PgUi
    $max = [int][Math]::Max(1, [Math]::Min(6, [Math]::Floor(($script:Window.ActualWidth - 600) / 155)))
    $ui.Chips.Children.Clear()
    if ($ui.Tab -ne 'install') { return }
    $sel = @($ui.Checks.Values | Where-Object { $_.Check.IsChecked } | Sort-Object { $_.App.Name })
    foreach ($c in @($sel | Select-Object -First $max)) {
        $b = New-Button -Text ($c.App.Name + '  ×') -Kind Small -Tag $c.App.Id -ToolTip 'Убрать' -OnClick { $e = $script:PgUi.Checks[[string]$this.Tag]; if ($e) { $e.Check.IsChecked = $false } }
        $b.Margin = New-Thickness 0, 0, 6, 0
        [void]$ui.Chips.Children.Add($b)
    }
    if ($sel.Count -gt $max) {
        $t = New-Text -Text ('ещё ' + ($sel.Count - $max)) -Size 13 -Color 'Muted' -Margin (4, 0, 0, 0)
        $t.ToolTip = (@($sel | Select-Object -Skip $max | ForEach-Object { $_.App.Name }) -join "`n")
        [void]$ui.Chips.Children.Add($t)
    }
}

function Update-ProgramSelection {
    $ui = $script:PgUi
    if (-not $ui -or -not $ui.Bar -or $ui.Bulk) { return }
    Update-ProgramChips
    $t = $ui.Bar.Text
    $t.Inlines.Clear()
    if ($ui.Tab -eq 'updates') {
        $n = @($ui.UpdChecks.Values | Where-Object { $_.IsChecked }).Count
        $t.Inlines.Add((New-Object System.Windows.Documents.Bold (New-Object System.Windows.Documents.Run ([string]$n))))
        $t.Inlines.Add((New-Object System.Windows.Documents.Run ' выбрано для обновления'))
        Set-ButtonText -Button $ui.ActBtn -Text 'Обновить'
        $ui.ActBtn.IsEnabled = ($n -gt 0) -and -not $ui.Running
        $ui.ClearBtn.Visibility = 'Collapsed'
    } else {
        $n = @($ui.Checks.Values | Where-Object { $_.Check.IsChecked }).Count
        $t.Inlines.Add((New-Object System.Windows.Documents.Bold (New-Object System.Windows.Documents.Run ([string]$n))))
        $r = New-Object System.Windows.Documents.Run ' выбрано'
        $r.Foreground = Get-Brush 'Muted'
        $t.Inlines.Add($r)
        Set-ButtonText -Button $ui.ActBtn -Text 'Установить'
        $ui.ClearBtn.Visibility = if ($n -gt 0) { 'Visible' } else { 'Collapsed' }
        $ui.ActBtn.IsEnabled = ($n -gt 0) -and -not $ui.Running
    }
}

function Start-ProgramAction {
    $ui = $script:PgUi
    if ($ui.Tab -eq 'updates') {
        $ids = @($ui.UpdChecks.Keys | Where-Object { $ui.UpdChecks[$_].IsChecked })
        $mode = 'upgrade'; $names = $ids; $apps = @()
    } else {
        $ids = @($ui.Checks.Keys | Where-Object { $ui.Checks[$_].Check.IsChecked })
        $mode = 'install'
        $apps = @($ids | ForEach-Object { $a = $ui.Checks[$_].App; @{ Id = $a.Id; Name = $a.Name; Portable = [bool]$a.Portable } } | Sort-Object { $_.Name })
        $names = @($apps | ForEach-Object { $_.Name })
    }
    if ($ids.Count -eq 0 -or $ui.Running) { return }
    $verb = if ($mode -eq 'install') { 'Установить' } else { 'Обновить' }
    if (-not (Show-Confirm -Message ($verb + ' (' + $ids.Count + "):`n  • " + ($names -join "`n  • ")) -Title 'Программы')) { return }
    # Пока идёт установка, вторую не запускаем: winget не ставит две программы сразу
    # (галочки меняются во время установки - кнопка иначе снова становилась активной).
    $ui.Running = $true
    $ui.ActBtn.IsEnabled = $false
    if ($mode -eq 'install') { Start-ProgramRun -Ids $ids -Mode $mode -Apps $apps; return }
    # Открытая программа обычно не даёт себя обновить - сначала спрашиваем, что с ней делать.
    $list = @($ids | ForEach-Object { @{ Id = $_; Name = $ui.UpdNames[$_] } })
    Start-BgTask -Name 'Проверка открытых программ' -Vars @{ List = $list } -Context $ids -Script { return @{ Open = @(Find-OpenPrograms -Apps $List) } } -OnDone {
        param($r, $err, $job)
        $ids = @($job.Context)
        $folders = @{}
        $open = @(if ($r) { $r.Open })
        if ($open.Count -and -not $job.Cancel) {
            $a = Show-CloseQuestion -Names @($open | ForEach-Object { $_.Name }) -Yes 'закрыть их и обновить' -No 'обновить остальное, эти пропустить' -Title 'Обновление программ'
            if ($a -eq 'yes') { foreach ($o in $open) { $folders[$o.Id] = $o.Folder } }
            elseif ($a -eq 'no') { $skip = @($open | ForEach-Object { $_.Id }); $ids = @($ids | Where-Object { $skip -notcontains $_ }) }
            else { $ids = @() }
        }
        if ($job.Cancel -or -not $ids.Count) { $script:PgUi.Running = $false; Update-ProgramSelection; return }
        Start-ProgramRun -Ids $ids -Mode 'upgrade' -CloseFolders $folders
    } | Out-Null
}

function Start-ProgramRun {
    param([string[]]$Ids, [string]$Mode, [object[]]$Apps = @(), [hashtable]$CloseFolders = @{})
    $verb = if ($Mode -eq 'install') { 'Установить' } else { 'Обновить' }
    Start-BgTask -Name ($verb + ' программы') -Vars @{ Ids = $Ids; Mode = $Mode; Apps = $Apps; CloseFolders = $CloseFolders } -Script { if ($Mode -eq 'install') { Install-CatalogApps -Apps $Apps } else { Install-WingetPackages -Ids $Ids -Mode $Mode -CloseFolders $CloseFolders } } -OnDone {
        param($r)
        $ui = $script:PgUi
        $ui.Running = $false
        Clear-ProgramSelection
        if ($r -and $r.Fail.Count) { Show-Info -Message ("Не получилось:`n" + ($r.Fail -join "`n") + "`n`nПодробности в журнале.") -Icon 'Warning' }
        $ui.UpdLoaded = $false
        Update-ProgramInstalled
        if ($script:UnUi) { $script:UnUi.Loaded = $false }
    } | Out-Null
}

function Start-WingetSetup {
    $ui = $script:PgUi
    if (-not (Show-Confirm -Message ('Установить winget (App Installer)?' + "`n`n" + 'Сначала PotatoPC попробует включить уже встроенный в Windows установщик. Если его нет - скачает около 300 МБ с официального GitHub Microsoft (microsoft/winget-cli) и проверит цифровую подпись перед установкой.') -Title 'winget')) { return }
    $ui.WgBtn.IsEnabled = $false
    Set-ButtonText -Button $ui.WgBtn -Text 'Устанавливаю…'
    Start-BgTask -Name 'Установка winget' -Script { Install-WingetClient } -OnDone {
        param($ok)
        $ui = $script:PgUi
        $ui.WgBtn.IsEnabled = $true
        Set-ButtonText -Button $ui.WgBtn -Text 'Установить winget'
        if ($ok) {
            $ui.Missing.Visibility = 'Collapsed'
            $ui.InstLoaded = $false; $ui.UpdLoaded = $false
            Update-ProgramInstalled
            Show-Info 'winget установлен - установка и обновление программ доступны.'
        } else {
            if (Show-Confirm -Message ('Автоматически поставить не получилось (подробности в журнале).' + "`n`n" + 'Открыть страницу «Установщик приложений» в Microsoft Store?') -Title 'winget') { Open-Path 'ms-windows-store://pdp/?productid=9NBLGGH4NNS1' }
        }
    } | Out-Null
}
