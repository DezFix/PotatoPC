# PAGE: look
# TITLE: Внешний вид
# ICON: monitor
# ORDER: 25
# BADGE: BETA

# Вкладка «Внешний вид»: слева живой пример рабочего стола, справа меню
# настроек по разделам с поиском. На ПК ничего не меняется до «Применить»;
# перед записью сохраняется снимок старых значений (откат - «История»).
# Версию Windows берём из $WinInfo (core\Config.ps1). Константы - функциями:
# фоновые потоки не видят $script:.

$script:LkUi = $null

# --- Данные: пути, разделы, настройки, значения по умолчанию, пресеты ---

function Get-LookPaths {
    return @{
        Adv    = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
        Exp    = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer'
        Pers   = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
        Desk   = 'HKCU:\Control Panel\Desktop'
        Metr   = 'HKCU:\Control Panel\Desktop\WindowMetrics'
        Colors = 'HKCU:\Control Panel\Colors'
        Wps    = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Wallpapers'
        Vfx    = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects'
        Icons  = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel'
        Bags   = 'HKCU:\Software\Microsoft\Windows\Shell\Bags\1\Desktop'
        Search = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search'
        Cdm    = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
        Dwm    = 'HKCU:\Software\Microsoft\Windows\DWM'
        Accent = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent'
        Feeds  = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Feeds'
        Cab    = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\CabinetState'
        DevTb  = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\TaskbarDeveloperSettings'
        PolExp = 'HKCU:\Software\Policies\Microsoft\Windows\Explorer'
        PolOld = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer'
        PolDsh = 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh'
        PolFeeds = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Feeds'
        Ctx    = 'HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}'
        Stuck  = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StuckRects3'
    }
}

function Get-LookIconIds {
    return [ordered]@{
        pc   = '{20D04FE0-3AEA-1069-A2D8-08002B30309D}'
        bin  = '{645FF040-5081-101B-9F08-00AA002F954E}'
        user = '{59031a47-3f72-44a7-89c5-5595fe6b30ee}'
        net  = '{F02C1A0D-BE21-4350-88B0-7367FC96EF3C}'
        cp   = '{5399E694-6CE5-4D6C-8FCE-1D8870FDCBA0}'
    }
}

function Get-LookCats {
    return [ordered]@{ theme = 'Тема и цвета'; desk = 'Рабочий стол'; tb = 'Панель задач'; start = 'Пуск'; exp = 'Проводник'; fx = 'Окна и эффекты' }
}

function Get-LookAccents { return @('#0078D4', '#10893E', '#CA5010', '#E3008C', '#8764B8', '#68768A') }

function Get-LookSpec {
    # Все настройки для этой версии Windows. Kind: tog | seg | multi | col. Keys - какие ключи состояния трогает.
    param([int]$Os = 11, [int]$Build = 0)
    $w10 = ($Os -eq 10)
    $T = { param($c, $k, $l, $h) @{ Cat = $c; K = $k; Keys = @($k); Kind = 'tog'; Label = $l; Hint = $h } }
    $S = { param($c, $k, $l, $h, $ch) @{ Cat = $c; K = $k; Keys = @($k); Kind = 'seg'; Label = $l; Hint = $h; Ch = $ch } }
    $list = @(
        (& $S 'theme' 'theme' 'Тема' 'Смешанная - тёмные панель задач и Пуск, светлые окна' @(@('light', 'Светлая'), @('dark', 'Тёмная'), @('mixed', 'Смешанная'))),
        @{ Cat = 'theme'; K = 'accent'; Keys = @('accent'); Kind = 'col'; Label = 'Цвет акцента'; Hint = 'Кнопки, выделение, подчёркивание открытых программ' },
        (& $T 'theme' 'accentBars' 'Акцент на Пуске и панели задач' 'Панель задач окрашивается в цвет акцента. Только при тёмной панели'),
        (& $T 'theme' 'accentTitle' 'Акцент на заголовках окон' 'Цветная полоса сверху у окон'),
        (& $T 'theme' 'transp' 'Прозрачность' 'Эффект стекла у панели и меню. Выкл - быстрее'),

        (& $S 'desk' 'wp' 'Обои' 'Однотонный фон чуть быстрее на слабых ПК' @(@('image', 'Картинка'), @('solid', 'Один цвет'))),
        (& $T 'desk' 'showIcons' 'Показывать значки' 'Спрятать все значки рабочего стола разом'),
        @{ Cat = 'desk'; K = 'icons'; Keys = @('pc', 'bin', 'user', 'net', 'cp'); Kind = 'multi'; Label = 'Системные значки'; Hint = 'Какие значки Windows показывать на рабочем столе'
           Ch = @(@('pc', 'Этот компьютер'), @('bin', 'Корзина'), @('user', 'Папка пользователя'), @('net', 'Сеть'), @('cp', 'Панель управления')) },
        (& $S 'desk' 'iconSize' 'Размер значков' '' @(@('small', 'Мелкие'), @('medium', 'Обычные'), @('large', 'Крупные'))),
        (& $T 'desk' 'autoArrange' 'Упорядочивать автоматически' 'Значки сами выстраиваются по сетке')
    )
    if ($w10) {
        $list += (& $S 'tb' 'pos' 'Положение на экране' '' @(@('bottom', 'Снизу'), @('top', 'Сверху'), @('left', 'Слева'), @('right', 'Справа')))
        $list += (& $T 'tb' 'small' 'Маленькие значки' 'Панель становится тоньше, как в Windows 7')
    } else {
        $list += (& $S 'tb' 'align' 'Расположение значков' 'Слева - как в Windows 10. Сама панель в Windows 11 бывает только снизу' @(@('left', 'Слева'), @('center', 'По центру')))
    }
    $list += @(
        (& $S 'tb' 'combine' 'Группировка кнопок' 'Без группировки у каждого окна своя кнопка с подписью' @(@('always', 'Всегда'), @('full', 'При заполнении'), @('never', 'Никогда'))),
        (& $T 'tb' 'autohide' 'Автоматически прятать' 'Панель появляется, когда мышь у края экрана'),
        (& $S 'tb' 'search' 'Поиск' '' @(@('hidden', 'Скрыть'), @('icon', 'Значок'), @('box', 'Поле'))),
        (& $T 'tb' 'taskview' 'Представление задач' 'Кнопка переключения окон и рабочих столов'),
        (& $T 'tb' 'widgets' $(if ($w10) { 'Новости и интересы' } else { 'Виджеты' }) 'Погода и новости. Работают в фоне'),
        (& $T 'tb' 'chat' $(if ($w10) { 'Кортана' } else { 'Copilot' }) $(if ($w10) { 'Кнопка голосового помощника' } else { 'В новых версиях Windows кнопки может уже не быть' }))
    )
    if ($w10) { $list += (& $T 'tb' 'trayAll' 'Все значки в трее' 'Без стрелки «^» - значки всех программ видны сразу') }
    else {
        $list += (& $T 'tb' 'showDesk' 'Кнопка «Свернуть всё» в углу' 'Тонкая полоска справа от часов')
        $list += (& $T 'tb' 'endTask' '«Завершить задачу» в меню панели' 'Правый клик по зависшей программе - закрыть её')
    }
    $list += @(
        (& $T 'tb' 'allMon' 'Панель на всех мониторах' 'Если подключено несколько экранов'),
        (& $T 'tb' 'seconds' 'Секунды на часах' '')
    )
    if ($w10) {
        $list += (& $S 'start' 'startSize' 'Вид меню Пуск' 'Компактный - только список программ, плитки убираются (закрепить новые нельзя, пока выбран этот вид)' @(@('compact', 'Компактный'), @('normal', 'Обычный'), @('full', 'Во весь экран')))
        $list += (& $T 'start' 'appList' 'Список всех программ' 'Алфавитный список в Пуске')
    } else {
        $list += (& $S 'start' 'startSize' 'Вид меню Пуск' 'Сколько места отдать значкам и рекомендациям' @(@('pins', 'Больше значков'), @('std', 'Стандарт'), @('recs', 'Больше рекомендаций')))
    }
    $list += @(
        (& $T 'start' 'recentApps' 'Недавно добавленные' 'Новые программы в начале списка'),
        (& $T 'start' 'mostUsed' 'Часто используемые' ''),
        (& $T 'start' 'recentFiles' 'Недавние файлы' $(if ($w10) { 'В списках переходов и Проводнике' } else { 'В разделе «Рекомендуем»' })),
        (& $T 'start' 'tips' 'Реклама и советы' 'Предложения приложений от Microsoft'),

        (& $S 'exp' 'openTo' 'Открывать в' '' @(@('home', $(if ($w10) { 'Быстрый доступ' } else { 'Главная' })), @('pc', 'Этот компьютер'))),
        (& $T 'exp' 'ext' 'Расширения файлов' 'Видно .exe, .docx - легче заметить вирус «фото.jpg.exe»'),
        (& $T 'exp' 'hidden' 'Скрытые файлы' '')
    )
    if (-not $w10) { $list += (& $T 'exp' 'compact' 'Компактный вид' 'Строки плотнее, больше файлов на экране') }
    $list += @(
        (& $T 'exp' 'checkboxes' 'Флажки для выбора файлов' 'Удобно выделять несколько файлов без Ctrl'),
        (& $T 'exp' 'fullPath' 'Полный путь в заголовке' 'C:\Users\…\Документы вместо «Документы»'),
        (& $T 'exp' 'qaRecent' 'Недавние файлы в быстром доступе' ''),
        (& $T 'exp' 'qaFreq' 'Часто используемые папки' '')
    )
    if (-not $w10) { $list += (& $S 'exp' 'ctx' 'Меню правой кнопки' 'Классическое - сразу все пункты, без «Показать дополнительные параметры»' @(@('classic', 'Классическое'), @('new', 'Новое'))) }
    $list += @(
        (& $T 'fx' 'anim' 'Анимации' 'Плавное открытие окон и меню. Выкл - отзывчивее'),
        (& $T 'fx' 'shadows' 'Тени под окнами' ''),
        (& $T 'fx' 'dragFull' 'Содержимое окна при перетаскивании' 'Выкл - тащится только рамка, легче для слабого ПК'),
        (& $T 'fx' 'fontSmooth' 'Сглаживание шрифтов' 'ClearType. Выключать не стоит'),
        (& $S 'fx' 'menuDelay' 'Скорость появления меню' '' @(@('fast', 'Быстро'), @('normal', 'Обычно'))),
        (& $T 'fx' 'snap' 'Прилипание окон к краям' 'Окно на пол-экрана при перетаскивании к краю'),
        (& $T 'fx' 'shake' 'Встряхнуть - свернуть остальные' 'Потрясти окно мышью за заголовок'),
        (& $S 'fx' 'altTab' 'Alt+Tab и вкладки Edge' '' @(@('0', 'Только окна'), @('3', '3 вкладки'), @('5', '5 вкладок'), @('20', 'Все')))
    )
    return $list
}

function Get-LookLabels {
    param([int]$Os = 11, [int]$Build = 0)
    $l = @{}
    foreach ($it in (Get-LookSpec -Os $Os -Build $Build)) {
        if ($it.Kind -eq 'multi') { foreach ($c in $it.Ch) { $l[$c[0]] = $c[1] } } else { $l[$it.K] = $it.Label }
    }
    return $l
}

function Get-LookDefaults {
    param([int]$Os = 11, [int]$Build = 0)
    $w10 = ($Os -eq 10)
    return @{ theme = $(if ($w10) { 'mixed' } else { 'light' }); accent = '#0078D4'; accentBars = $false; accentTitle = $false; transp = $true
        wp = 'image'; showIcons = $true; pc = $false; bin = $true; user = $false; net = $false; cp = $false; iconSize = 'medium'; autoArrange = $false
        pos = 'bottom'; align = $(if ($w10) { 'left' } else { 'center' }); small = $false; combine = 'always'; autohide = $false; search = 'box'; taskview = $true; widgets = $true
        chat = $(if ($w10) { $true } else { $Build -lt 26100 }); trayAll = $false; showDesk = $true; endTask = $false; allMon = $true; seconds = $false
        startSize = $(if ($w10) { 'normal' } else { 'std' }); appList = $true; recentApps = $true; mostUsed = $true; recentFiles = $true; tips = $true
        openTo = 'home'; ext = $false; hidden = $false; compact = $false; checkboxes = $false; fullPath = $false; qaRecent = $true; qaFreq = $true; ctx = $(if ($w10) { 'classic' } else { 'new' })
        anim = $true; shadows = $true; dragFull = $true; fontSmooth = $true; menuDelay = 'normal'; snap = $true; shake = $w10; altTab = $(if ($w10) { '5' } else { '3' }) }
}

function Get-LookPresets {
    param([int]$Os = 11, [int]$Build = 0)
    $w10 = ($Os -eq 10)
    return @(
        @{ Id = 'clean'; Name = 'Чисто и удобно'; Desc = 'Тёмная тема, без виджетов и рекламы, видны расширения файлов'
           Set = @{ theme = 'dark'; align = 'left'; search = 'icon'; taskview = $false; widgets = $false; chat = $false; pc = $true; tips = $false; recentFiles = $false; ext = $true; openTo = 'pc'; ctx = 'classic'; endTask = $true } }
        @{ Id = 'classic'; Name = 'Классика'; Desc = $(if ($w10) { 'Как в Windows 7: маленькие значки, компактный Пуск без плиток' } else { 'Как в Windows 7/10: панель слева, классическое меню ПКМ' })
           Set = @{ theme = 'light'; align = 'left'; search = 'hidden'; taskview = $false; widgets = $false; chat = $false; small = $w10; combine = 'full'; pc = $true; user = $true; cp = $true; tips = $false
                    startSize = $(if ($w10) { 'compact' } else { 'pins' }); ext = $true; openTo = 'pc'; ctx = 'classic'; transp = $false; seconds = $true; altTab = '0' } }
        @{ Id = 'potato'; Name = 'Для слабого ПК'; Desc = 'Без прозрачности, анимаций и теней, однотонные обои'
           Set = @{ wp = 'solid'; transp = $false; anim = $false; shadows = $false; dragFull = $false; menuDelay = 'fast'; widgets = $false; chat = $false; search = 'icon'; taskview = $false; tips = $false; ctx = 'classic'; ext = $true; altTab = '0' } }
        @{ Id = 'def'; Name = 'Как в Windows'; Desc = ('Стандартный вид Windows ' + $Os + ' - всё как после установки'); Set = (Get-LookDefaults -Os $Os -Build $Build) }
    )
}

# --- Реестр: чтение ---

function Get-LookReg {
    param([string]$Path, [string]$Name, $Default = $null)
    try {
        $k = Get-Item -LiteralPath $Path -ErrorAction Stop
        $v = $k.GetValue($Name, $null, 'DoNotExpandEnvironmentNames')
        if ($null -eq $v) { return $Default }
        if ($v -is [array]) { return , $v }   # иначе byte[] развалится на отдельные байты
        return $v
    } catch { return $Default }
}

function ConvertTo-LookDword {
    param([uint32]$Value)
    return [BitConverter]::ToInt32([BitConverter]::GetBytes($Value), 0)
}

function ConvertFrom-LookAbgr {
    param($Value)
    $u = [BitConverter]::ToUInt32([BitConverter]::GetBytes([int]$Value), 0)
    $r = $u -band 0xFF; $g = ($u -shr 8) -band 0xFF; $b = ($u -shr 16) -band 0xFF
    return ('#{0:X2}{1:X2}{2:X2}' -f $r, $g, $b)
}

function Get-LookStartXml { return (Join-Path $env:ProgramData 'PotatoPC\start-compact.xml') }

function Get-LookState {
    # Текущий вид этого ПК (HKCU того, кто запустил PotatoPC).
    param([int]$Os = 11, [int]$Build = 0)
    $P = Get-LookPaths
    $w10 = ($Os -eq 10)
    $d = Get-LookDefaults -Os $Os -Build $Build
    $on = { param($path, $name, $def) ([int](Get-LookReg $path $name $def) -ne 0) }
    $s = @{}
    $apps = [int](Get-LookReg $P.Pers 'AppsUseLightTheme' 1); $sys = [int](Get-LookReg $P.Pers 'SystemUsesLightTheme' $(if ($w10) { 0 } else { 1 }))
    $s.theme = if ($apps -eq 0) { 'dark' } elseif ($sys -eq 0) { 'mixed' } else { 'light' }
    $ac = Get-LookReg $P.Dwm 'AccentColor' $null
    $s.accent = if ($null -ne $ac) { try { ConvertFrom-LookAbgr $ac } catch { $d.accent } } else { $d.accent }
    $s.accentBars = & $on $P.Pers 'ColorPrevalence' 0
    $s.accentTitle = & $on $P.Dwm 'ColorPrevalence' 0
    $s.transp = & $on $P.Pers 'EnableTransparency' 1

    $wpPath = [string](Get-LookReg $P.Desk 'Wallpaper' '')
    $s.wp = if ($wpPath) { 'image' } else { 'solid' }
    $s.wpPath = $wpPath
    $s.showIcons = -not (& $on $P.Adv 'HideIcons' 0)
    $ids = Get-LookIconIds
    foreach ($k in $ids.Keys) {
        $v = Get-LookReg $P.Icons $ids[$k] $null
        $s[$k] = if ($null -eq $v) { [bool]$d[$k] } else { ([int]$v -eq 0) }
    }
    $isz = [int](Get-LookReg $P.Bags 'IconSize' 48)
    $s.iconSize = if ($isz -le 36) { 'small' } elseif ($isz -ge 64) { 'large' } else { 'medium' }
    $s.autoArrange = (([int64](Get-LookReg $P.Bags 'FFlags' 0) -band 1) -ne 0)

    $s.pos = 'bottom'; $s.autohide = $false
    $st = Get-LookReg $P.Stuck 'Settings' $null
    if ($st -is [byte[]] -and $st.Length -gt 12) {
        $s.autohide = (($st[8] -band 1) -ne 0)
        if ($w10) { $s.pos = switch ([int]$st[12]) { 0 { 'left' } 1 { 'top' } 2 { 'right' } default { 'bottom' } } }
    }
    $s.align = if ($w10) { 'left' } elseif ([int](Get-LookReg $P.Adv 'TaskbarAl' 1) -eq 0) { 'left' } else { 'center' }
    $s.small = $w10 -and (& $on $P.Adv 'TaskbarSmallIcons' 0)
    $s.combine = switch ([int](Get-LookReg $P.Adv 'TaskbarGlomLevel' 0)) { 1 { 'full' } 2 { 'never' } default { 'always' } }
    $s.search = switch ([int](Get-LookReg $P.Search 'SearchboxTaskbarMode' 2)) { 0 { 'hidden' } 1 { 'icon' } default { 'box' } }
    $s.taskview = & $on $P.Adv 'ShowTaskViewButton' 1
    if ($w10) {
        $off = ($null -ne (Get-LookReg $P.PolFeeds 'EnableFeeds' $null) -and [int](Get-LookReg $P.PolFeeds 'EnableFeeds' 1) -eq 0)
        $s.widgets = (-not $off) -and ([int](Get-LookReg $P.Feeds 'ShellFeedsTaskbarViewMode' 0) -ne 2)
        $s.chat = & $on $P.Adv 'ShowCortanaButton' 1
    } else {
        $off = ($null -ne (Get-LookReg $P.PolDsh 'AllowNewsAndInterests' $null) -and [int](Get-LookReg $P.PolDsh 'AllowNewsAndInterests' 1) -eq 0)
        $s.widgets = (-not $off) -and (& $on $P.Adv 'TaskbarDa' 1)
        $cp = Get-LookReg $P.Adv 'ShowCopilotButton' $null
        $s.chat = if ($null -eq $cp) { [bool]$d.chat } else { ([int]$cp -ne 0) }
    }
    $s.trayAll = ([int](Get-LookReg $P.Exp 'EnableAutoTray' 1) -eq 0)
    $s.showDesk = & $on $P.Adv 'TaskbarSd' 1
    $s.endTask = & $on $P.DevTb 'TaskbarEndTask' 0
    $s.allMon = & $on $P.Adv 'MMTaskbarEnabled' 1
    $s.seconds = & $on $P.Adv 'ShowSecondsInSystemClock' 0

    if ($w10) {
        $s.startSize = 'normal'
        if ([int](Get-LookReg $P.PolExp 'ForceStartSize' 0) -eq 2) { $s.startSize = 'full' }
        elseif ([int](Get-LookReg $P.PolExp 'LockedStartLayout' 0) -eq 1 -and [string](Get-LookReg $P.PolExp 'StartLayoutFile' '') -like '*start-compact.xml') { $s.startSize = 'compact' }
    } else {
        $s.startSize = switch ([int](Get-LookReg $P.Adv 'Start_Layout' 0)) { 1 { 'pins' } 2 { 'recs' } default { 'std' } }
    }
    $s.appList = ([int](Get-LookReg $P.PolOld 'NoStartMenuMorePrograms' 0) -eq 0)
    $s.recentApps = ([int](Get-LookReg $P.PolExp 'HideRecentlyAddedApps' 0) -eq 0)
    $s.mostUsed = & $on $P.Adv 'Start_TrackProgs' 1
    $s.recentFiles = & $on $P.Adv 'Start_TrackDocs' 1
    $s.tips = & $on $P.Cdm 'SubscribedContent-338388Enabled' 1

    $s.openTo = if ([int](Get-LookReg $P.Adv 'LaunchTo' 2) -eq 1) { 'pc' } else { 'home' }
    $s.ext = ([int](Get-LookReg $P.Adv 'HideFileExt' 1) -eq 0)
    $s.hidden = ([int](Get-LookReg $P.Adv 'Hidden' 2) -eq 1)
    $s.compact = & $on $P.Adv 'UseCompactMode' 0
    $s.checkboxes = & $on $P.Adv 'AutoCheckSelect' 0
    $s.fullPath = & $on $P.Cab 'FullPath' 0
    $s.qaRecent = & $on $P.Exp 'ShowRecent' 1
    $s.qaFreq = & $on $P.Exp 'ShowFrequent' 1
    $s.ctx = if ($w10) { 'classic' } elseif (Test-Path -LiteralPath ($P.Ctx + '\InprocServer32')) { 'classic' } else { 'new' }

    $s.anim = ([string](Get-LookReg $P.Metr 'MinAnimate' '1') -ne '0')
    $mask = Get-LookReg $P.Desk 'UserPreferencesMask' $null
    $s.shadows = if ($mask -is [byte[]] -and $mask.Length -gt 2) { (($mask[2] -band 4) -ne 0) } else { $true }
    $s.dragFull = ([string](Get-LookReg $P.Desk 'DragFullWindows' '1') -ne '0')
    $s.fontSmooth = ([string](Get-LookReg $P.Desk 'FontSmoothing' '2') -ne '0')
    $md = 400; [void][int]::TryParse([string](Get-LookReg $P.Desk 'MenuShowDelay' '400'), [ref]$md)
    $s.menuDelay = if ($md -le 150) { 'fast' } else { 'normal' }
    $s.snap = ([string](Get-LookReg $P.Desk 'WindowArrangementActive' '1') -ne '0')
    $sh = Get-LookReg $P.Adv 'DisallowShaking' $null
    $s.shake = if ($null -eq $sh) { [bool]$d.shake } else { ([int]$sh -eq 0) }
    $at = Get-LookReg $P.Adv 'MultiTaskingAltTabFilter' $null
    $s.altTab = if ($null -eq $at) { $d.altTab } else { switch ([int]$at) { 0 { '20' } 1 { '5' } 2 { '3' } default { '0' } } }
    return $s
}

# --- Реестр: что записать ---

function Get-LookAccentPalette {
    # AccentPalette: 8 оттенков по 4 байта (R, G, B, 0) от светлого к тёмному; 4-й - сам акцент.
    param([string]$Hex)
    $c = [System.Windows.Media.ColorConverter]::ConvertFromString($Hex)
    $mix = { param($v, $t, $k) [byte][Math]::Round($v + ($t - $v) * $k) }
    $steps = @(@(255, 0.6), @(255, 0.4), @(255, 0.2), @(0, 0), @(0, 0.25), @(0, 0.45), @(0, 0.65), @(0, 0.8))
    $bytes = New-Object byte[] 32
    for ($i = 0; $i -lt 8; $i++) {
        $t = $steps[$i][0]; $k = $steps[$i][1]
        $bytes[$i * 4] = & $mix $c.R $t $k; $bytes[$i * 4 + 1] = & $mix $c.G $t $k; $bytes[$i * 4 + 2] = & $mix $c.B $t $k; $bytes[$i * 4 + 3] = 0
    }
    return , $bytes
}

function Get-LookOps {
    # Что записать в реестр для одной настройки. Op: @{ P; N; V; T } | @{ P; N; Del } | @{ Ctx } | @{ File; Text }.
    # Soft - ошибку не считаем провалом. $State - всё желаемое состояние (нужно для общих двоичных значений).
    param([string]$Key, $Value, [int]$Os = 11, [string]$WpPath = '', [hashtable]$State = @{})
    $P = Get-LookPaths
    $w10 = ($Os -eq 10)
    $b = { param($x) if ($x) { 1 } else { 0 } }
    $dw = { param($p, $n, $v, [switch]$Soft) @{ P = $p; N = $n; V = $v; T = 'DWord'; Soft = [bool]$Soft } }
    $sz = { param($p, $n, $v) @{ P = $p; N = $n; V = [string]$v; T = 'String' } }
    $del = { param($p, $n) @{ P = $p; N = $n; Del = $true } }
    switch ($Key) {
        'theme' {
            $apps = if ($Value -eq 'dark') { 0 } else { 1 }
            $sys = if ($Value -eq 'light') { 1 } else { 0 }
            return @((& $dw $P.Pers 'AppsUseLightTheme' $apps), (& $dw $P.Pers 'SystemUsesLightTheme' $sys))
        }
        'accentBars' { return @(& $dw $P.Pers 'ColorPrevalence' (& $b $Value)) }
        'accentTitle' { return @(& $dw $P.Dwm 'ColorPrevalence' (& $b $Value)) }
        'transp' { return @(& $dw $P.Pers 'EnableTransparency' (& $b $Value)) }
        'accent' {
            $c = [System.Windows.Media.ColorConverter]::ConvertFromString([string]$Value)
            $pal = Get-LookAccentPalette -Hex ([string]$Value)
            $abgr = ConvertTo-LookDword ([uint32](4278190080 + [int]$c.B * 65536 + [int]$c.G * 256 + [int]$c.R))
            $dark = ConvertTo-LookDword ([uint32](4278190080 + [int]$pal[18] * 65536 + [int]$pal[17] * 256 + [int]$pal[16]))
            $argb = ConvertTo-LookDword ([uint32](3288334336 + [int]$c.R * 65536 + [int]$c.G * 256 + [int]$c.B))
            return @(
                @{ P = $P.Accent; N = 'AccentPalette'; V = $pal; T = 'Binary' }
                (& $dw $P.Accent 'AccentColorMenu' $abgr), (& $dw $P.Accent 'StartColorMenu' $dark)
                (& $dw $P.Dwm 'AccentColor' $abgr), (& $dw $P.Dwm 'ColorizationColor' $argb), (& $dw $P.Dwm 'ColorizationAfterglow' $argb)
                (& $dw $P.Desk 'AutoColorization' 0 -Soft))
        }
        'wp' {
            if ($Value -eq 'solid') { return @((& $sz $P.Desk 'Wallpaper' ''), (& $sz $P.Colors 'Background' '45 79 115'), (& $dw $P.Wps 'BackgroundType' 1 -Soft)) }
            $path = $WpPath
            if (-not $path) {
                foreach ($f in @('Web\Wallpaper\Windows\img19.jpg', 'Web\Wallpaper\Windows\img0.jpg')) { $x = Join-Path $env:WINDIR $f; if (Test-Path -LiteralPath $x) { $path = $x; break } }
            }
            return @((& $sz $P.Desk 'Wallpaper' $path), (& $dw $P.Wps 'BackgroundType' 0 -Soft))
        }
        'showIcons' { return @(& $dw $P.Adv 'HideIcons' $(if ($Value) { 0 } else { 1 })) }
        { $_ -in 'pc', 'bin', 'user', 'net', 'cp' } {
            $id = (Get-LookIconIds)[$Key]
            $v = if ($Value) { 0 } else { 1 }
            return @((& $dw $P.Icons $id $v), (& $dw ($P.Icons -replace 'NewStartPanel$', 'ClassicStartMenu') $id $v -Soft))
        }
        'iconSize' { return @(& $dw $P.Bags 'IconSize' $(switch ($Value) { 'small' { 32 } 'large' { 96 } default { 48 } })) }
        'autoArrange' {
            $ff = [int64](Get-LookReg $P.Bags 'FFlags' 1075839520)
            $ff = if ($Value) { $ff -bor 1 } else { $ff -band (-bnot [int64]1) }
            return @(& $dw $P.Bags 'FFlags' (ConvertTo-LookDword ([uint32]($ff -band 0xFFFFFFFFL))))
        }
        { $_ -in 'pos', 'autohide' } {
            # StuckRects3\Settings: байт 8, бит 0 - автоскрытие; байт 12 - сторона (0 слева, 1 сверху, 2 справа, 3 снизу).
            $st = Get-LookReg $P.Stuck 'Settings' $null
            if (-not ($st -is [byte[]]) -or $st.Length -le 12) { throw 'нет данных о панели задач (StuckRects3)' }
            $nb = [byte[]]$st.Clone()
            $hide = if ($State.ContainsKey('autohide')) { [bool]$State.autohide } else { (($st[8] -band 1) -ne 0) }
            if ($Key -eq 'autohide') { $hide = [bool]$Value }
            $nb[8] = [byte](($st[8] -band 0xFE) -bor $(if ($hide) { 1 } else { 0 }))
            if ($w10) {
                $pos = if ($Key -eq 'pos') { [string]$Value } elseif ($State.ContainsKey('pos')) { [string]$State.pos } else { $null }
                if ($pos) { $nb[12] = [byte]$(switch ($pos) { 'left' { 0 } 'top' { 1 } 'right' { 2 } default { 3 } }) }
            }
            return @(@{ P = $P.Stuck; N = 'Settings'; V = $nb; T = 'Binary' })
        }
        'align' { if ($w10) { return @() }; return @(& $dw $P.Adv 'TaskbarAl' $(if ($Value -eq 'left') { 0 } else { 1 })) }
        'small' { if (-not $w10) { return @() }; return @(& $dw $P.Adv 'TaskbarSmallIcons' (& $b $Value)) }
        'combine' { $v = switch ($Value) { 'full' { 1 } 'never' { 2 } default { 0 } }; return @((& $dw $P.Adv 'TaskbarGlomLevel' $v), (& $dw $P.Adv 'MMTaskbarGlomLevel' $v -Soft)) }
        'search' { $v = switch ($Value) { 'hidden' { 0 } 'icon' { 1 } default { 2 } }; return @(& $dw $P.Search 'SearchboxTaskbarMode' $v) }
        'taskview' { return @(& $dw $P.Adv 'ShowTaskViewButton' (& $b $Value)) }
        'widgets' {
            # Свежие сборки защищают TaskbarDa/ShellFeeds от записи - тогда работает политика.
            if ($w10) {
                if ($Value) { return @((& $del $P.PolFeeds 'EnableFeeds'), (& $dw $P.Feeds 'ShellFeedsTaskbarViewMode' 0 -Soft)) }
                return @((& $dw $P.Feeds 'ShellFeedsTaskbarViewMode' 2 -Soft), (& $dw $P.PolFeeds 'EnableFeeds' 0))
            }
            if ($Value) { return @((& $del $P.PolDsh 'AllowNewsAndInterests'), (& $dw $P.Adv 'TaskbarDa' 1 -Soft)) }
            return @((& $dw $P.Adv 'TaskbarDa' 0 -Soft), (& $dw $P.PolDsh 'AllowNewsAndInterests' 0))
        }
        'chat' {
            if ($w10) { return @(& $dw $P.Adv 'ShowCortanaButton' (& $b $Value)) }
            return @((& $dw $P.Adv 'ShowCopilotButton' (& $b $Value)), (& $dw $P.Adv 'TaskbarMn' (& $b $Value) -Soft))
        }
        'trayAll' { return @(& $dw $P.Exp 'EnableAutoTray' $(if ($Value) { 0 } else { 1 })) }
        'showDesk' { return @(& $dw $P.Adv 'TaskbarSd' (& $b $Value)) }
        'endTask' { return @(& $dw $P.DevTb 'TaskbarEndTask' (& $b $Value)) }
        'allMon' { return @(& $dw $P.Adv 'MMTaskbarEnabled' (& $b $Value)) }
        'seconds' { return @(& $dw $P.Adv 'ShowSecondsInSystemClock' (& $b $Value)) }
        'startSize' {
            if (-not $w10) { return @(& $dw $P.Adv 'Start_Layout' $(switch ($Value) { 'pins' { 1 } 'recs' { 2 } default { 0 } })) }
            $xml = Get-LookStartXml
            switch ($Value) {
                'compact' {
                    # Пустая закреплённая раскладка: плиток нет - Пуск сжимается до списка программ.
                    $text = '<LayoutModificationTemplate xmlns:defaultlayout="http://schemas.microsoft.com/Start/2014/FullDefaultLayout" xmlns:start="http://schemas.microsoft.com/Start/2014/StartLayout" Version="1" xmlns="http://schemas.microsoft.com/Start/2014/LayoutModification"><LayoutOptions StartTileGroupCellWidth="6" /><DefaultLayoutOverride><StartLayoutCollection><defaultlayout:StartLayout GroupCellWidth="6" /></StartLayoutCollection></DefaultLayoutOverride></LayoutModificationTemplate>'
                    return @(@{ File = $xml; Text = $text }, (& $dw $P.PolExp 'LockedStartLayout' 1), @{ P = $P.PolExp; N = 'StartLayoutFile'; V = $xml; T = 'ExpandString' }, (& $del $P.PolExp 'ForceStartSize'))
                }
                'full' { return @((& $dw $P.PolExp 'ForceStartSize' 2), (& $del $P.PolExp 'LockedStartLayout'), (& $del $P.PolExp 'StartLayoutFile')) }
                default { return @((& $del $P.PolExp 'ForceStartSize'), (& $del $P.PolExp 'LockedStartLayout'), (& $del $P.PolExp 'StartLayoutFile')) }
            }
        }
        'appList' { if ($Value) { return @(& $del $P.PolOld 'NoStartMenuMorePrograms') }; return @(& $dw $P.PolOld 'NoStartMenuMorePrograms' 1) }
        'recentApps' { if ($Value) { return @(& $del $P.PolExp 'HideRecentlyAddedApps') }; return @(& $dw $P.PolExp 'HideRecentlyAddedApps' 1) }
        'mostUsed' { return @(& $dw $P.Adv 'Start_TrackProgs' (& $b $Value)) }
        'recentFiles' { return @(& $dw $P.Adv 'Start_TrackDocs' (& $b $Value)) }
        'tips' {
            $ops = @((& $dw $P.Cdm 'SubscribedContent-338388Enabled' (& $b $Value)), (& $dw $P.Cdm 'SystemPaneSuggestionsEnabled' (& $b $Value) -Soft))
            if (-not $w10) { $ops += (& $dw $P.Adv 'Start_IrisRecommendations' (& $b $Value) -Soft) }
            return $ops
        }
        'openTo' { return @(& $dw $P.Adv 'LaunchTo' $(if ($Value -eq 'pc') { 1 } else { 2 })) }
        'ext' { return @(& $dw $P.Adv 'HideFileExt' $(if ($Value) { 0 } else { 1 })) }
        'hidden' { return @(& $dw $P.Adv 'Hidden' $(if ($Value) { 1 } else { 2 })) }
        'compact' { return @(& $dw $P.Adv 'UseCompactMode' (& $b $Value)) }
        'checkboxes' { return @(& $dw $P.Adv 'AutoCheckSelect' (& $b $Value)) }
        'fullPath' { return @(& $dw $P.Cab 'FullPath' (& $b $Value)) }
        'qaRecent' { return @(& $dw $P.Exp 'ShowRecent' (& $b $Value)) }
        'qaFreq' { return @(& $dw $P.Exp 'ShowFrequent' (& $b $Value)) }
        'ctx' { if ($w10) { return @() }; return @(@{ Ctx = $(if ($Value -eq 'classic') { 'on' } else { 'off' }) }) }
        'anim' { return @((& $sz $P.Metr 'MinAnimate' $(if ($Value) { '1' } else { '0' })), (& $dw $P.Adv 'TaskbarAnimations' (& $b $Value)), (& $dw $P.Vfx 'VisualFXSetting' 3 -Soft)) }
        'shadows' {
            $m = Get-LookReg $P.Desk 'UserPreferencesMask' $null
            if (-not ($m -is [byte[]]) -or $m.Length -le 2) { throw 'нет UserPreferencesMask' }
            $nm = [byte[]]$m.Clone()
            $nm[2] = [byte]$(if ($Value) { $m[2] -bor 4 } else { $m[2] -band 0xFB })
            return @(@{ P = $P.Desk; N = 'UserPreferencesMask'; V = $nm; T = 'Binary' }, (& $dw $P.Vfx 'VisualFXSetting' 3 -Soft))
        }
        'dragFull' { return @(& $sz $P.Desk 'DragFullWindows' $(if ($Value) { '1' } else { '0' })) }
        'fontSmooth' { return @(& $sz $P.Desk 'FontSmoothing' $(if ($Value) { '2' } else { '0' })) }
        'menuDelay' { return @(& $sz $P.Desk 'MenuShowDelay' $(if ($Value -eq 'fast') { '100' } else { '400' })) }
        'snap' { return @(& $sz $P.Desk 'WindowArrangementActive' $(if ($Value) { '1' } else { '0' })) }
        'shake' { return @(& $dw $P.Adv 'DisallowShaking' $(if ($Value) { 0 } else { 1 })) }
        'altTab' { return @(& $dw $P.Adv 'MultiTaskingAltTabFilter' $(switch ([string]$Value) { '20' { 0 } '5' { 1 } '3' { 2 } default { 3 } })) }
    }
    return @()
}

# --- Применение и откат (фон) ---

function Initialize-LookNative {
    if ('PotatoPC.LookNative' -as [type]) { return }
    Add-Type -Namespace 'PotatoPC' -Name 'LookNative' -MemberDefinition @'
[DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)] public static extern bool SystemParametersInfo(uint a, uint p, string v, uint f);
[DllImport("user32.dll", EntryPoint = "SystemParametersInfoW", SetLastError = true)] public static extern bool SystemParametersInfoPtr(uint a, uint p, System.IntPtr v, uint f);
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern System.IntPtr SendMessageTimeout(System.IntPtr h, uint m, System.UIntPtr w, string l, uint f, uint t, out System.UIntPtr r);
[DllImport("user32.dll")] public static extern bool SetSysColors(int c, int[] e, int[] v);
'@
}

function Sync-LookSpi {
    # Передать Windows «живые» настройки окон из реестра - без перезахода.
    $P = Get-LookPaths
    $N = [PotatoPC.LookNative]
    $z = [System.IntPtr]::Zero
    $anim = ([string](Get-LookReg $P.Metr 'MinAnimate' '1') -ne '0')
    $mem = [System.Runtime.InteropServices.Marshal]::AllocHGlobal(8)
    try {
        [System.Runtime.InteropServices.Marshal]::WriteInt32($mem, 0, 8)
        [System.Runtime.InteropServices.Marshal]::WriteInt32($mem, 4, $(if ($anim) { 1 } else { 0 }))
        [void]$N::SystemParametersInfoPtr(0x49, 8, $mem, 3)
    } finally { [System.Runtime.InteropServices.Marshal]::FreeHGlobal($mem) }
    [void]$N::SystemParametersInfoPtr(0x1043, 0, [System.IntPtr]$(if ($anim) { 1 } else { 0 }), 3)
    $mask = Get-LookReg $P.Desk 'UserPreferencesMask' $null
    if ($mask -is [byte[]] -and $mask.Length -gt 2) { [void]$N::SystemParametersInfoPtr(0x1025, 0, [System.IntPtr]$(if ($mask[2] -band 4) { 1 } else { 0 }), 3) }
    [void]$N::SystemParametersInfoPtr(0x25, $(if ([string](Get-LookReg $P.Desk 'DragFullWindows' '1') -ne '0') { 1 } else { 0 }), $z, 3)
    [void]$N::SystemParametersInfoPtr(0x4B, $(if ([string](Get-LookReg $P.Desk 'FontSmoothing' '2') -ne '0') { 1 } else { 0 }), $z, 3)
    $md = 400; [void][int]::TryParse([string](Get-LookReg $P.Desk 'MenuShowDelay' '400'), [ref]$md)
    [void]$N::SystemParametersInfoPtr(0x6B, [uint32]$md, $z, 3)
    [void]$N::SystemParametersInfoPtr(0x83, $(if ([string](Get-LookReg $P.Desk 'WindowArrangementActive' '1') -ne '0') { 1 } else { 0 }), $z, 3)
}

function Update-LookShell {
    # Фон. Сообщить Windows о новых настройках и при необходимости перезапустить Проводник и Пуск.
    param([string[]]$Keys = @(), [switch]$All)
    try { Initialize-LookNative } catch { Write-Log ('Внешний вид: ' + $_.Exception.Message) 'warn'; return }
    $P = Get-LookPaths
    $live = @('wp', 'anim', 'shadows', 'dragFull', 'fontSmooth', 'menuDelay', 'snap')
    try {
        if ($All -or $Keys -contains 'wp') {
            $wall = [string](Get-LookReg $P.Desk 'Wallpaper' '')
            if (-not $wall) { [void][PotatoPC.LookNative]::SetSysColors(1, @(1), @(0x734F2D)) }
            [void][PotatoPC.LookNative]::SystemParametersInfo(0x14, 0, $wall, 3)
        }
        if ($All -or @($Keys | Where-Object { $_ -in $live -and $_ -ne 'wp' }).Count) { Sync-LookSpi }
        $r = [System.UIntPtr]::Zero
        foreach ($msg in @('ImmersiveColorSet', 'WindowsThemeElement', 'TraySettings', 'Policy')) {
            [void][PotatoPC.LookNative]::SendMessageTimeout([System.IntPtr]0xFFFF, 0x1A, [System.UIntPtr]::Zero, $msg, 2, 2000, [ref]$r)
        }
    } catch { Write-Log ('Внешний вид: Windows не приняла часть настроек сразу - они применятся после перезахода. ' + $_.Exception.Message) 'warn' }
    if ($All -or @($Keys | Where-Object { $_ -notin $live }).Count) {
        Write-Log 'Перезапуск Проводника…'
        Get-Process -Name explorer -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        if ($All -or @($Keys | Where-Object { $_ -in 'startSize', 'appList', 'recentApps', 'mostUsed', 'recentFiles', 'tips' }).Count) {
            Get-Process -Name StartMenuExperienceHost -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        }
        Start-Sleep -Seconds 2
        if (-not (Get-Process -Name explorer -ErrorAction SilentlyContinue)) { Start-Process -FilePath (Join-Path $env:WINDIR 'explorer.exe') }
    }
}

function Save-LookSnapshot {
    # Старые значения всех затрагиваемых ключей - для отката.
    param([object[]]$Ops)
    $recs = @()
    $seen = @{}
    foreach ($op in $Ops) {
        if ($op.File) { continue }
        if ($op.Ctx) {
            if ($seen.ContainsKey('ctx')) { continue }
            $seen['ctx'] = 1
            $P = Get-LookPaths
            $recs += @{ Ctx = $true; Ex = (Test-Path -LiteralPath ($P.Ctx + '\InprocServer32')) }
            continue
        }
        $id = $op.P + '|' + $op.N
        if ($seen.ContainsKey($id)) { continue }
        $seen[$id] = 1
        $rec = @{ P = $op.P; N = $op.N; Ex = $false; V = $null; T = '' }
        try {
            $k = Get-Item -LiteralPath $op.P -ErrorAction Stop
            $v = $k.GetValue($op.N, $null, 'DoNotExpandEnvironmentNames')
            if ($null -ne $v) {
                $rec.Ex = $true; $rec.T = [string]$k.GetValueKind($op.N)
                $rec.V = if ($v -is [byte[]]) { @([int[]]$v) } else { $v }
            }
        } catch {}
        $recs += $rec
    }
    if (-not (Test-Path -LiteralPath $BackupFolder)) { New-Item -ItemType Directory -Path $BackupFolder -Force | Out-Null }
    $f = Join-Path $BackupFolder ('look-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.json')
    [System.IO.File]::WriteAllText($f, (ConvertTo-Json -InputObject @($recs) -Depth 5), (New-Object System.Text.UTF8Encoding($false)))
    return $f
}

function Remove-LookValue {
    # Нет значения - уже хорошо; есть, но не удаляется (нет прав) - это ошибка, молчать нельзя.
    param([string]$Path, [string]$Name)
    $k = Get-Item -LiteralPath $Path -ErrorAction SilentlyContinue
    if ($k -and @($k.GetValueNames()) -contains $Name) { Remove-ItemProperty -LiteralPath $Path -Name $Name -Force -ErrorAction Stop }
}

function Invoke-LookOp {
    param($Op)
    if ($Op.File) {
        $dir = Split-Path $Op.File -Parent
        if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
        [System.IO.File]::WriteAllText($Op.File, [string]$Op.Text, (New-Object System.Text.UTF8Encoding($false)))
        return
    }
    if ($Op.Ctx) {
        $P = Get-LookPaths
        if ($Op.Ctx -eq 'on') {
            $k = $P.Ctx + '\InprocServer32'
            if (-not (Test-Path -LiteralPath $k)) { New-Item -Path $k -Force -ErrorAction Stop | Out-Null }
            Set-Item -LiteralPath $k -Value '' -ErrorAction Stop
        } elseif (Test-Path -LiteralPath $P.Ctx) { Remove-Item -LiteralPath $P.Ctx -Recurse -Force -ErrorAction Stop }
        return
    }
    if ($Op.Del) {
        Remove-LookValue -Path $Op.P -Name $Op.N
        return
    }
    if (-not (Test-Path -LiteralPath $Op.P)) { New-Item -Path $Op.P -Force -ErrorAction Stop | Out-Null }
    $val = $Op.V
    if ($Op.T -eq 'Binary') { $val = [byte[]]@($Op.V) }
    New-ItemProperty -LiteralPath $Op.P -Name $Op.N -Value $val -PropertyType $Op.T -Force -ErrorAction Stop | Out-Null
}

function Invoke-LookApply {
    # Фон. $Changes: ключ -> новое значение; $State - всё желаемое состояние. Возвращает @{ Ok; Fail; Snapshot }.
    param([hashtable]$Changes, [hashtable]$State = @{}, [int]$Os = 11, [int]$Build = 0, [string]$WpPath = '')
    $lbl = Get-LookLabels -Os $Os -Build $Build
    $all = @()
    $byKey = @{}
    $okKeys = @(); $fail = @()
    foreach ($k in @($Changes.Keys)) {
        try { $ops = @(Get-LookOps -Key $k -Value $Changes[$k] -Os $Os -WpPath $WpPath -State $State); $byKey[$k] = $ops; $all += $ops }
        catch { $fail += $k; Write-Log ('Внешний вид: «' + $lbl[$k] + '» - ' + $_.Exception.Message) 'warn' }
    }
    $snap = Save-LookSnapshot -Ops $all
    Write-Log ('Как было - сохранено: ' + $snap)
    foreach ($k in $byKey.Keys) {
        $good = $true
        foreach ($op in $byKey[$k]) {
            try { Invoke-LookOp $op } catch {
                if ($op.Soft) { continue }
                $good = $false
                Write-Log ('Внешний вид: «' + $lbl[$k] + '» не записалось: ' + $_.Exception.Message) 'warn'
            }
        }
        if ($good) { $okKeys += $k } else { $fail += $k }
    }
    Update-LookShell -Keys $okKeys
    $names = @($okKeys | ForEach-Object { $lbl[$_] })
    if ($okKeys.Count) {
        Write-Log ('Внешний вид применён: ' + ($names -join ', ')) 'ok'
        Add-History -Kind 'look' -Name ('Внешний вид: ' + $okKeys.Count + ' изм.') -Detail ($names -join ', ') -Ref $snap
    }
    if ($fail.Count) { Add-History -Kind 'look' -Name 'Внешний вид: часть настроек не применилась' -Result 'err' -Detail (@($fail | ForEach-Object { $lbl[$_] }) -join ', ') }
    return @{ Ok = $okKeys; Fail = $fail; Snapshot = $snap }
}

function Restore-LookSnapshot {
    # Фон. Вернуть значения из снимка look-*.json.
    param([string]$File)
    # В PowerShell 5.1 ConvertFrom-Json отдаёт массив одним объектом - раскладываем.
    $recs = @(Get-Content -LiteralPath $File -Raw -Encoding UTF8 | ConvertFrom-Json | ForEach-Object { $_ })
    $bad = 0
    foreach ($r in $recs) {
        try {
            if ($r.Ctx) { Invoke-LookOp @{ Ctx = $(if ($r.Ex) { 'on' } else { 'off' }) }; continue }
            if ($r.Ex) {
                $v = $r.V
                $t = [string]$r.T
                if ($t -eq 'Binary') { $v = [byte[]]@($r.V) } elseif ($t -eq 'DWord') { $v = [int]$r.V } elseif ($t -eq 'QWord') { $v = [long]$r.V }
                if (-not (Test-Path -LiteralPath $r.P)) { New-Item -Path $r.P -Force | Out-Null }
                New-ItemProperty -LiteralPath $r.P -Name $r.N -Value $v -PropertyType $t -Force -ErrorAction Stop | Out-Null
            } else { Remove-LookValue -Path $r.P -Name $r.N }
        } catch { $bad++; Write-Log ('Откат: ' + $r.P + ' ' + $r.N + ' - ' + $_.Exception.Message) 'warn' }
    }
    Update-LookShell -All
    if ($bad -eq 0) { Write-Log 'Внешний вид возвращён как было' 'ok' }
    Add-History -Kind 'look' -Name 'Откат внешнего вида' -Result $(if ($bad) { 'err' } else { 'ok' })
    return ($bad -eq 0)
}

# --- Страница ---

function Build-Page_look {
    $ui = @{ Os = [int]$WinInfo.Major; Build = [int]$WinInfo.Build; Cat = 'tb'; Q = ''; Busy = $false }
    $ui.Spec = @(Get-LookSpec -Os $ui.Os -Build $ui.Build)
    $ui.Reset = New-Button -Text 'Сбросить всё' -OnClick { Reset-LookDraft }
    $ui.Apply = New-Button -Text 'Применить' -Icon 'check' -Kind Primary -OnClick { Invoke-LookApplyUi }
    $bar = New-ActionBar -Right @($ui.Reset, $ui.Apply)
    $ui.Bar = $bar
    $ui.Search = New-TextInput -Placeholder 'Найти настройку: секунды, значки, Пуск…' -Clear -Width 300
    $ui.Search.Add_TextChanged({ $script:LkUi.Q = ([string]$this.Text).Trim(); if (-not $script:LkUi.NoSearchEvent) { Update-LookPanel; Update-LookPreviewOnly } })
    $L = New-PageLayout -Title 'Внешний вид' -Subtitle ('Определено: ' + $WinInfo.Name + ' · ' + $ui.Spec.Count + ' настроек. На ПК ничего не меняется, пока не нажмёте «Применить».') -HeaderRight @($ui.Search) -ActionBar $bar.Root

    $ui.Presets = New-Object System.Windows.Controls.Primitives.UniformGrid
    $ui.Presets.Columns = 4
    $ui.Presets.Margin = New-Thickness 0, 0, -10, 14
    [void]$L.Body.Children.Add($ui.Presets)

    $g = New-Object System.Windows.Controls.Grid
    $c1 = New-Object System.Windows.Controls.ColumnDefinition; $c1.Width = New-Object System.Windows.GridLength 1, 'Star'
    $c2 = New-Object System.Windows.Controls.ColumnDefinition; $c2.Width = New-Object System.Windows.GridLength 1.15, 'Star'
    [void]$g.ColumnDefinitions.Add($c1); [void]$g.ColumnDefinitions.Add($c2)

    # слева: пример и список изменений
    $left = New-Stack -Margin (0, 0, 16, 0)
    $vb = New-Object System.Windows.Controls.Viewbox
    $vb.Stretch = 'Uniform'; $vb.HorizontalAlignment = 'Stretch'
    $ui.PreviewHost = New-Object System.Windows.Controls.Border
    $vb.Child = $ui.PreviewHost
    [void]$left.Children.Add($vb)
    [void]$left.Children.Add((New-Text -Text 'Нажмите на элемент примера - справа откроется его раздел. Правая кнопка по рабочему столу - меню ПКМ.' -Size 12 -Color 'Muted' -Wrap -Margin (0, 8, 0, 12)))
    $ui.ChTitle = New-Text -Text '' -Size 13 -Weight 'SemiBold'
    $ui.ChBody = New-Object System.Windows.Controls.WrapPanel
    $ui.ChBody.Margin = New-Thickness 0, 10, 0, 0
    $chs = New-Stack -Children @($ui.ChTitle, $ui.ChBody)
    [void]$left.Children.Add((New-Card -Child $chs -Padding (16, 14, 16, 12) -Background 'Panel'))
    [void]$g.Children.Add($left)

    # справа: разделы + настройки
    $rg = New-Object System.Windows.Controls.Grid
    $rc1 = New-Object System.Windows.Controls.ColumnDefinition; $rc1.Width = 172
    [void]$rg.ColumnDefinitions.Add($rc1); [void]$rg.ColumnDefinitions.Add((New-Object System.Windows.Controls.ColumnDefinition))
    $ui.Cats = New-Stack
    $catB = New-Object System.Windows.Controls.Border
    $catB.BorderBrush = Get-Brush 'Line'; $catB.BorderThickness = New-Thickness 0, 0, 1, 0; $catB.Padding = New-Thickness 8
    $catB.Child = $ui.Cats
    [void]$rg.Children.Add($catB)
    $ui.PanelScroll = New-Object System.Windows.Controls.ScrollViewer
    $ui.PanelScroll.VerticalScrollBarVisibility = 'Auto'; $ui.PanelScroll.HorizontalScrollBarVisibility = 'Disabled'
    $ui.PanelScroll.Height = 560
    $ui.Panel = New-Stack -Margin (20, 14, 18, 14)
    $ui.PanelScroll.Content = $ui.Panel
    [System.Windows.Controls.Grid]::SetColumn($ui.PanelScroll, 1)
    [void]$rg.Children.Add($ui.PanelScroll)
    $rcard = New-Card -Child $rg -Padding 0 -Background 'Panel'
    $rcard.VerticalAlignment = 'Top'
    [System.Windows.Controls.Grid]::SetColumn($rcard, 1)
    [void]$g.Children.Add($rcard)
    [void]$L.Body.Children.Add($g)
    [void]$L.Body.Children.Add((New-Hint -Text 'Настройки пишутся в профиль того, кто запустил PotatoPC. После «Применить» Проводник перезапустится - панель задач на секунду пропадёт. Вернуть как было можно на странице «История и откаты».' -Margin (0, 16, 0, 0)))
    $script:LkUi = $ui
    return $L.Root
}

function Show-Page_look {
    param($Arg)
    $ui = $script:LkUi
    if ($ui.Busy) { return }
    # Несохранённый черновик не теряем при переходе между вкладками.
    if ($ui.Cur -and (Get-LookChanges).Count -gt 0) { Update-LookView; return }
    Read-LookCurrent
}

function Read-LookCurrent {
    $ui = $script:LkUi
    try { $ui.Cur = Get-LookState -Os $ui.Os -Build $ui.Build } catch { Write-Log ('Внешний вид: не прочитались настройки - ' + $_.Exception.Message) 'err'; $ui.Cur = Get-LookDefaults -Os $ui.Os -Build $ui.Build }
    $ui.S = $ui.Cur.Clone()
    Update-LookView
}

function Set-LookValue {
    param([string]$Key, $Value)
    $script:LkUi.S[$Key] = $Value
    Update-LookView
}

function Select-LookCat {
    param([string]$Cat)
    $ui = $script:LkUi
    $ui.Cat = $Cat
    if ($ui.Q) { $ui.NoSearchEvent = $true; $ui.Search.Text = ''; $ui.NoSearchEvent = $false; $ui.Q = '' }
    $ui.PanelScroll.ScrollToTop()
    Update-LookView
}

function Select-LookZone {
    # Клик по примеру: элемент -> раздел меню.
    param([string]$Zone)
    $map = @{ desktop = 'desk'; icons = 'desk'; taskbar = 'tb'; clock = 'tb'; start = 'start'; explorer = 'exp'; context = 'exp' }
    $c = $map[$Zone]; if (-not $c) { $c = 'desk' }
    Select-LookCat $c
}

function Reset-LookDraft {
    $ui = $script:LkUi
    $ui.S = $ui.Cur.Clone()
    Update-LookView
}

function Get-LookChanges {
    $ui = $script:LkUi
    $ch = [ordered]@{}
    foreach ($it in $ui.Spec) { foreach ($k in $it.Keys) { if ($ui.S[$k] -ne $ui.Cur[$k]) { $ch[$k] = $ui.S[$k] } } }
    return $ch
}

function Invoke-LookApplyUi {
    $ui = $script:LkUi
    if ($ui.Busy) { return }
    $ch = Get-LookChanges
    if ($ch.Count -eq 0) { return }
    $lbl = Get-LookLabels -Os $ui.Os -Build $ui.Build
    $list = (@($ch.Keys | ForEach-Object { '  • ' + $lbl[$_] }) -join "`n")
    if (-not (Show-Confirm -Message ("Применить изменения?`n`n" + $list + "`n`nПроводник перезапустится - панель задач на секунду пропадёт. Старые значения сохранятся для отката.") -Title 'Внешний вид')) { return }
    $ui.Busy = $true
    $ui.Apply.IsEnabled = $false; $ui.Reset.IsEnabled = $false
    $ui.Bar.Text.Text = 'Применяю…'
    $chh = @{}; foreach ($k in $ch.Keys) { $chh[$k] = $ch[$k] }
    Start-BgTask -Name 'Внешний вид' -Vars @{ Ch = $chh; St = $ui.S.Clone(); Os = $ui.Os; Bd = $ui.Build; Wp = [string]$ui.Cur.wpPath } -Script {
        Invoke-LookApply -Changes $Ch -State $St -Os $Os -Build $Bd -WpPath $Wp
    } -OnDone {
        param($r, $err)
        $ui = $script:LkUi
        $ui.Busy = $false
        if ($err) { Write-Log ('Внешний вид: ' + $err) 'err' }
        Read-LookCurrent
        if ($r -and @($r.Ok).Count) {
            $ui.Bar.Text.Text = 'Применено: ' + @($r.Ok).Count + ' изм. Вернуть - «История и откаты».'
            $ui.Bar.Text.Foreground = Get-Brush 'Ok'
        }
        if ($r -and @($r.Fail).Count) {
            $ui.Bar.Text.Text = 'Применено: ' + @($r.Ok).Count + ', не получилось: ' + @($r.Fail).Count + ' - подробности в журнале'
            $ui.Bar.Text.Foreground = Get-Brush 'Warn'
        }
    } | Out-Null
}

# --- Меню настроек ---

function Test-LookMatch {
    param($It, [string]$Q)
    if (-not $Q) { return $true }
    $cats = Get-LookCats
    $t = ([string]$It.Label + ' ' + [string]$It.Hint + ' ' + [string]$cats[$It.Cat])
    if ($It.Ch) { foreach ($c in $It.Ch) { $t += ' ' + [string]$c[1] } }
    return $t.ToLowerInvariant().Contains($Q.ToLowerInvariant())
}

function Test-LookItemChanged {
    param($It)
    $ui = $script:LkUi
    foreach ($k in $It.Keys) { if ($ui.S[$k] -ne $ui.Cur[$k]) { return $true } }
    return $false
}

function New-LookRow {
    param($It, [bool]$First, [bool]$ShowCat)
    $ui = $script:LkUi
    $b = New-Object System.Windows.Controls.Border
    $b.BorderBrush = Get-Brush 'Line'; $b.BorderThickness = New-Thickness 0, $(if ($First) { 0 } else { 1 }), 0, 0
    $b.Padding = New-Thickness 0, $(if ($First) { 2 } else { 12 }), 0, 12
    $sp = New-Stack
    $head = New-Object System.Windows.Controls.DockPanel
    if ($It.Kind -eq 'tog') {
        $tg = New-Toggle -Checked ([bool]$ui.S[$It.K]) -Tag $It.K -OnClick { Set-LookValue -Key ([string]$this.Tag) -Value ([bool]$this.IsChecked) }
        $tg.VerticalAlignment = 'Top'; $tg.Margin = New-Thickness 12, 0, 0, 0
        [System.Windows.Controls.DockPanel]::SetDock($tg, 'Right'); [void]$head.Children.Add($tg)
    }
    $ls = New-Stack
    if ($ShowCat) { $cn = [string]((Get-LookCats)[[string]$It.Cat]); [void]$ls.Children.Add((New-Text -Text $cn.ToUpperInvariant() -Size 10 -Color 'Muted' -Margin (0, 0, 0, 3))) }
    $tl = New-Stack -Orientation Horizontal
    [void]$tl.Children.Add((New-Text -Text $It.Label -Size 13 -Weight 'SemiBold'))
    if (Test-LookItemChanged $It) {
        $dot = New-Object System.Windows.Shapes.Ellipse
        $dot.Width = 7; $dot.Height = 7; $dot.Fill = Get-Brush 'Accent'; $dot.Margin = New-Thickness 7, 0, 0, 0; $dot.VerticalAlignment = 'Center'
        $dot.ToolTip = 'Изменено - ещё не применено'
        [void]$tl.Children.Add($dot)
    }
    [void]$ls.Children.Add($tl)
    if ($It.Hint) { [void]$ls.Children.Add((New-Text -Text $It.Hint -Size 12 -Color 'Muted' -Wrap -Margin (0, 3, 0, 0))) }
    [void]$head.Children.Add($ls)
    [void]$sp.Children.Add($head)
    if ($It.Kind -in 'seg', 'multi') {
        $wp = New-Object System.Windows.Controls.WrapPanel
        $wp.Margin = New-Thickness 0, 9, 0, 0
        foreach ($c in $It.Ch) {
            if ($It.Kind -eq 'seg') {
                $btn = New-Button -Text $c[1] -Kind Chip -Tag @($It.K, $c[0]) -OnClick { Set-LookValue -Key ([string]$this.Tag[0]) -Value ([string]$this.Tag[1]) }
                Set-ChipActive -Button $btn -Active ([string]$ui.S[$It.K] -eq [string]$c[0])
            } else {
                $btn = New-Button -Text $c[1] -Kind Chip -Tag ([string]$c[0]) -OnClick { Set-LookValue -Key ([string]$this.Tag) -Value (-not [bool]$script:LkUi.S[[string]$this.Tag]) }
                Set-ChipActive -Button $btn -Active ([bool]$ui.S[$c[0]])
            }
            $btn.Margin = New-Thickness 0, 0, 6, 6
            [void]$wp.Children.Add($btn)
        }
        [void]$sp.Children.Add($wp)
    }
    if ($It.Kind -eq 'col') {
        $wp = New-Object System.Windows.Controls.WrapPanel
        $wp.Margin = New-Thickness 0, 9, 0, 0
        $list = @(Get-LookAccents)
        if ($list -notcontains [string]$ui.Cur.accent) { $list = @([string]$ui.Cur.accent) + $list }
        foreach ($c in $list) {
            $e = New-Object System.Windows.Controls.Border
            $e.Width = 28; $e.Height = 28; $e.CornerRadius = New-Object System.Windows.CornerRadius 14
            $e.Background = Get-Brush $c; $e.Margin = New-Thickness 0, 0, 9, 6
            $e.BorderThickness = New-Thickness 2
            $e.BorderBrush = if ([string]$ui.S.accent -eq $c) { Get-Brush 'Text' } else { [System.Windows.Media.Brushes]::Transparent }
            $e.Cursor = [System.Windows.Input.Cursors]::Hand; $e.Tag = $c
            $e.ToolTip = if ($c -eq [string]$ui.Cur.accent) { 'Сейчас на ПК' } else { $c }
            $e.Add_MouseLeftButtonUp({ Set-LookValue -Key 'accent' -Value ([string]$this.Tag) })
            [void]$wp.Children.Add($e)
        }
        [void]$sp.Children.Add($wp)
    }
    $b.Child = $sp
    return $b
}

function Update-LookPanel {
    $ui = $script:LkUi
    if (-not $ui -or -not $ui.S) { return }
    $cats = Get-LookCats
    # разделы
    $ui.Cats.Children.Clear()
    foreach ($c in $cats.Keys) {
        $n = @($ui.Spec | Where-Object { $_.Cat -eq $c -and (Test-LookItemChanged $_) }).Count
        $dp = New-Object System.Windows.Controls.DockPanel
        $dp.LastChildFill = $true
        if ($n -gt 0) {
            $bd = New-Object System.Windows.Controls.Border
            $bd.Background = Get-Brush 'Accent'; $bd.CornerRadius = New-Object System.Windows.CornerRadius 9; $bd.MinWidth = 18; $bd.Height = 18; $bd.Padding = New-Thickness 5, 0, 5, 0
            $bt = New-Text -Text ([string]$n) -Size 11 -Color 'OnAccent' -Weight 'Bold'; $bt.HorizontalAlignment = 'Center'
            $bd.Child = $bt
            [System.Windows.Controls.DockPanel]::SetDock($bd, 'Right'); [void]$dp.Children.Add($bd)
        }
        $active = (-not $ui.Q -and $ui.Cat -eq $c)
        $t = New-Object System.Windows.Controls.TextBlock
        $t.Text = $cats[$c]; $t.VerticalAlignment = 'Center'; $t.FontSize = 13
        [void]$dp.Children.Add($t)
        $btn = New-Object System.Windows.Controls.Button
        $btn.Style = $script:Window.FindResource('BtnNav')
        $btn.Content = $dp; $btn.Tag = $c; $btn.MinHeight = 38; $btn.HorizontalContentAlignment = 'Stretch'
        $btn.Margin = New-Thickness 0, 0, 0, 2
        if ($active) { $btn.Background = Get-Brush 'AccentDim'; $btn.Foreground = Get-Brush 'Accent'; $btn.FontWeight = 'SemiBold' } else { $btn.Foreground = Get-Brush 'Muted' }
        $btn.Add_Click({ Select-LookCat ([string]$this.Tag) })
        [void]$ui.Cats.Children.Add($btn)
    }
    # настройки
    $ui.Panel.Children.Clear()
    if ($ui.Q) { $items = @($ui.Spec | Where-Object { Test-LookMatch $_ $ui.Q }) } else { $items = @($ui.Spec | Where-Object { $_.Cat -eq $ui.Cat }) }
    $title = if ($ui.Q) { 'Найдено: ' + $items.Count } else { $cats[$ui.Cat] }
    [void]$ui.Panel.Children.Add((New-Text -Text $title -Size 17 -Weight 'Bold' -Margin (0, 0, 0, 10)))
    if ($ui.Q -and $items.Count -eq 0) { [void]$ui.Panel.Children.Add((New-Text -Text 'Ничего не нашлось. Попробуйте другое слово.' -Size 13 -Color 'Muted')) }
    $i = 0
    foreach ($it in $items) { [void]$ui.Panel.Children.Add((New-LookRow -It $it -First ($i -eq 0) -ShowCat ([bool]$ui.Q))); $i++ }
}

function Update-LookPreviewOnly {
    $ui = $script:LkUi
    if (-not $ui -or -not $ui.S) { return }
    try { $ui.PreviewHost.Child = New-LookPreview } catch { Write-Log ('Внешний вид: пример не нарисовался - ' + $_.Exception.Message) 'err' }
}

function Update-LookView {
    $ui = $script:LkUi
    if (-not $ui -or -not $ui.S) { return }
    $keys = @(); foreach ($it in $ui.Spec) { $keys += $it.Keys }

    # пресеты
    $ui.Presets.Children.Clear()
    foreach ($p in (Get-LookPresets -Os $ui.Os -Build $ui.Build)) {
        $active = $true
        foreach ($k in $p.Set.Keys) { if ($keys -notcontains $k) { continue }; if ($ui.S[$k] -ne $p.Set[$k]) { $active = $false; break } }
        $sp = New-Stack
        $hd = New-Object System.Windows.Controls.DockPanel
        if ($active) { $a = New-Text -Text 'выбрано' -Size 11 -Color 'Accent'; [System.Windows.Controls.DockPanel]::SetDock($a, 'Right'); [void]$hd.Children.Add($a) }
        [void]$hd.Children.Add((New-Text -Text $p.Name -Size 13 -Weight 'SemiBold'))
        [void]$sp.Children.Add($hd)
        [void]$sp.Children.Add((New-Text -Text $p.Desc -Size 11 -Color 'Muted' -Wrap -Margin (0, 4, 0, 0)))
        $card = New-Card -Child $sp -Padding (14, 10, 14, 10) -Background $(if ($active) { 'AccentDim' } else { 'Card' }) -Border $(if ($active) { 'Accent' } else { 'Line' })
        $card.Margin = New-Thickness 0, 0, 10, 0
        $card.Cursor = [System.Windows.Input.Cursors]::Hand
        $card.Tag = $p.Id
        $card.Add_MouseLeftButtonUp({ Use-LookPreset -Id ([string]$this.Tag) })
        [void]$ui.Presets.Children.Add($card)
    }

    Update-LookPreviewOnly

    # список изменений
    $ch = Get-LookChanges
    $lbl = Get-LookLabels -Os $ui.Os -Build $ui.Build
    $ui.ChTitle.Text = if ($ch.Count) { 'Изменено: ' + $ch.Count } else { 'Изменения' }
    $ui.ChBody.Children.Clear()
    if ($ch.Count -eq 0) { [void]$ui.ChBody.Children.Add((New-Text -Text 'Пока ничего не изменено. Выберите пресет сверху или поменяйте настройку справа.' -Size 12 -Color 'Muted' -Wrap)) }
    $multi = @('pc', 'bin', 'user', 'net', 'cp')
    foreach ($k in $ch.Keys) {
        $txt = if ($k -in $multi) { $(if ($ui.S[$k]) { '+ ' } else { '− ' }) + $lbl[$k] } else { $lbl[$k] }
        $row = New-Stack -Orientation Horizontal
        [void]$row.Children.Add((New-Text -Text $txt -Size 12 -Color 'Accent'))
        $x = New-Text -Text '✕' -Size 11 -Color 'Accent' -Margin (8, 0, 0, 0)
        $x.Cursor = [System.Windows.Input.Cursors]::Hand; $x.Tag = $k; $x.ToolTip = 'Вернуть как было'
        $x.Add_MouseLeftButtonUp({ $k = [string]$this.Tag; Set-LookValue -Key $k -Value $script:LkUi.Cur[$k] })
        [void]$row.Children.Add($x)
        $chip = New-Object System.Windows.Controls.Border
        $chip.Background = Get-Brush 'AccentDim'; $chip.CornerRadius = New-Object System.Windows.CornerRadius 7
        $chip.Padding = New-Thickness 10, 4, 8, 5; $chip.Margin = New-Thickness 0, 0, 6, 6
        $chip.Child = $row
        [void]$ui.ChBody.Children.Add($chip)
    }

    Update-LookPanel

    # нижняя панель
    if (-not $ui.Busy) {
        $n = $ch.Count
        $word = if ($n -eq 1) { 'изменение ждёт' } elseif ($n -ge 2 -and $n -le 4) { 'изменения ждут' } else { 'изменений ждут' }
        $ui.Bar.Text.Foreground = Get-Brush 'Text'
        $ui.Bar.Text.Text = if ($n -eq 0) { 'Изменений нет' } else { [string]$n + ' ' + $word + ' применения' }
        $ui.Apply.IsEnabled = ($n -gt 0); $ui.Reset.IsEnabled = ($n -gt 0)
    }
}

function Use-LookPreset {
    param([string]$Id)
    $ui = $script:LkUi
    $p = @(Get-LookPresets -Os $ui.Os -Build $ui.Build | Where-Object { $_.Id -eq $Id })
    if (-not $p.Count) { return }
    $keys = @(); foreach ($it in $ui.Spec) { $keys += $it.Keys }
    foreach ($k in $p[0].Set.Keys) { if ($keys -contains $k) { $ui.S[$k] = $p[0].Set[$k] } }
    Update-LookView
}

# --- Пример рабочего стола ---

function Get-LookPal {
    param([bool]$Dark, [bool]$BarDark, [bool]$Transp)
    $p = if ($Dark) { @{ Win = '#202020'; Fg = '#EDEDED'; Sub = '#9A9A9A'; Bar = '#2B2B2B'; Side = '#272727'; Box = '#2B2B2B'; BoxLine = '#3A3A3A' } }
         else { @{ Win = '#F9F9F9'; Fg = '#1B1B1B'; Sub = '#666666'; Bar = '#EEF0F3'; Side = '#F1F3F6'; Box = '#FFFFFF'; BoxLine = '#D6D9DE' } }
    if ($Transp) { $p.Win = '#E6' + $p.Win.TrimStart('#') }
    $p.Tb = if ($BarDark) { if ($Transp) { '#C21C1C1C' } else { '#1C1C1C' } } else { if ($Transp) { '#C7EEF0F4' } else { '#E9ECF0' } }
    $p.TbFg = if ($BarDark) { '#EDEDED' } else { '#1B1B1B' }
    $p.TbSub = if ($BarDark) { '#9A9A9A' } else { '#666666' }
    $p.TbBox = if ($BarDark) { '#33FFFFFF' } else { '#FFFFFF' }
    $p.Menu = if ($BarDark) { if ($Transp) { '#EB202020' } else { '#202020' } } else { $p.Win }
    $p.MenuFg = if ($BarDark) { '#EDEDED' } else { '#1B1B1B' }
    $p.MenuSide = if ($BarDark) { '#272727' } else { '#F1F3F6' }
    return $p
}

function New-LkBox {
    param([double]$W = [double]::NaN, [double]$H = [double]::NaN, [string]$Bg = '#00000000', [double]$R = 0, $X = $null, $Y = $null, $Child = $null)
    $b = New-Object System.Windows.Controls.Border
    if (-not [double]::IsNaN($W)) { $b.Width = $W }
    if (-not [double]::IsNaN($H)) { $b.Height = $H }
    $b.Background = Get-Brush $Bg
    if ($R -gt 0) { $b.CornerRadius = New-Object System.Windows.CornerRadius $R }
    if ($null -ne $X) { [System.Windows.Controls.Canvas]::SetLeft($b, [double]$X) }
    if ($null -ne $Y) { [System.Windows.Controls.Canvas]::SetTop($b, [double]$Y) }
    if ($null -ne $Child) { $b.Child = $Child }
    return $b
}

function New-LkText {
    param([string]$Text, [double]$Size = 11, [string]$Color = '#FFFFFF', [string]$Weight = 'Normal')
    return (New-Text -Text $Text -Size $Size -Color $Color -Weight $Weight)
}

function Add-LkClick {
    # Клик по элементу примера открывает его раздел. Tag = зона.
    param($El, [string]$Zone)
    $El.Tag = $Zone
    $El.Cursor = [System.Windows.Input.Cursors]::Hand
    if ($null -eq $El.Background) { $El.Background = [System.Windows.Media.Brushes]::Transparent }
    $El.Add_MouseLeftButtonUp({ param($s, $e) $e.Handled = $true; Select-LookZone ([string]$this.Tag) })
}

function Test-LkZoneSel {
    param([string]$Zone)
    $ui = $script:LkUi
    if ($ui.Q) { return $false }
    $map = @{ desktop = 'desk'; icons = 'desk'; taskbar = 'tb'; clock = 'tb'; start = 'start'; explorer = 'exp'; context = 'exp' }
    return ($map[$Zone] -eq $ui.Cat)
}

function New-LkZone {
    # Рамка вокруг зоны: жёлтая у раздела, который открыт, пунктир при наведении.
    param($Child, [string]$Zone, [double]$R = 6, $X = $null, $Y = $null)
    $b = New-Object System.Windows.Controls.Border
    $b.BorderThickness = New-Thickness 2
    $b.CornerRadius = New-Object System.Windows.CornerRadius ($R + 2)
    $sel = Test-LkZoneSel $Zone
    $b.BorderBrush = if ($sel) { Get-Brush 'Accent' } else { [System.Windows.Media.Brushes]::Transparent }
    $b.Child = $Child
    if ($null -ne $X) { [System.Windows.Controls.Canvas]::SetLeft($b, [double]$X - 2) }
    if ($null -ne $Y) { [System.Windows.Controls.Canvas]::SetTop($b, [double]$Y - 2) }
    Add-LkClick $b $Zone
    if (-not $sel) {
        $b.Add_MouseEnter({ $this.BorderBrush = Get-Brush '#99F5B544' })
        $b.Add_MouseLeave({ $this.BorderBrush = [System.Windows.Media.Brushes]::Transparent })
    }
    return $b
}

function New-LkWinLogo {
    param([string]$Color, [double]$Size = 18)
    $c = New-Object System.Windows.Controls.Canvas
    $c.Width = $Size; $c.Height = $Size
    $h = ($Size - 2) / 2
    foreach ($p in @(@(0, 0), @(1, 0), @(0, 1), @(1, 1))) {
        $r = New-Object System.Windows.Shapes.Rectangle
        $r.Width = $h; $r.Height = $h; $r.RadiusX = 1; $r.RadiusY = 1; $r.Fill = Get-Brush $Color
        [System.Windows.Controls.Canvas]::SetLeft($r, $p[0] * ($h + 2)); [System.Windows.Controls.Canvas]::SetTop($r, $p[1] * ($h + 2))
        [void]$c.Children.Add($r)
    }
    return $c
}

function New-LkTbItem {
    param($Content, [double]$H = 36, [double]$MinW = 36, [double]$R = 6)
    $b = New-LkBox -H $H -R $R -Child $Content
    $b.MinWidth = $MinW; $b.Padding = New-Thickness 6, 0, 6, 0; $b.Margin = New-Thickness 1, 0, 1, 0
    $b.VerticalAlignment = 'Center'
    if ($Content -is [System.Windows.FrameworkElement]) { $Content.HorizontalAlignment = 'Center'; $Content.VerticalAlignment = 'Center' }
    Add-LkClick $b 'taskbar'
    return $b
}

function New-LkShadow {
    param([double]$Blur = 24)
    return (New-Object System.Windows.Media.Effects.DropShadowEffect -Property @{ BlurRadius = $Blur; ShadowDepth = 6; Opacity = 0.45 })
}

$script:LkWallCache = @{}
function Get-LookWallpaperBrush {
    # Настоящие обои этого ПК в уменьшенном виде (картинка читается один раз).
    param([string]$Path)
    if (-not $Path -or -not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $null }
    if ($script:LkWallCache.ContainsKey($Path)) { return $script:LkWallCache[$Path] }
    $br = $null
    try {
        $bi = New-Object System.Windows.Media.Imaging.BitmapImage
        $bi.BeginInit(); $bi.UriSource = New-Object System.Uri $Path; $bi.DecodePixelWidth = 800; $bi.CacheOption = 'OnLoad'; $bi.EndInit(); $bi.Freeze()
        $br = New-Object System.Windows.Media.ImageBrush $bi
        $br.Stretch = 'UniformToFill'; $br.Freeze()
    } catch {}
    $script:LkWallCache[$Path] = $br
    return $br
}

function New-LookPreview {
    $ui = $script:LkUi
    $s = $ui.S
    $w10 = ($ui.Os -eq 10)
    $dark = ($s.theme -eq 'dark')
    $barDark = ($s.theme -ne 'light')
    $pal = Get-LookPal -Dark $dark -BarDark $barDark -Transp ([bool]$s.transp)
    $acc = [string]$s.accent
    if ($s.accentBars -and $barDark) { $pal.Tb = $acc; $pal.TbFg = '#FFFFFF'; $pal.TbSub = '#E6FFFFFF'; $pal.Menu = $acc; $pal.MenuFg = '#FFFFFF'; $pal.MenuSide = '#26000000' }
    $W = 800; $H = 452
    $tbH = if ($w10) { if ($s.small) { 32 } else { 40 } } else { 44 }
    # Сторона экрана (только Windows 10). $vW - ширина боковой панели; $ox/$oy/$rx - сдвиг содержимого стола.
    $pos = if ($w10) { [string]$s.pos } else { 'bottom' }
    $vert = ($pos -eq 'left' -or $pos -eq 'right')
    $vW = if ($s.small) { 48 } else { 62 }
    $hide = [bool]$s.autohide
    $ox = if ($pos -eq 'left' -and -not $hide) { $vW } else { 0 }
    $oy = if ($pos -eq 'top' -and -not $hide) { $tbH } else { 0 }
    $rx = if ($pos -eq 'right' -and -not $hide) { $vW } else { 0 }

    $cv = New-Object System.Windows.Controls.Canvas
    $cv.Width = $W; $cv.Height = $H; $cv.ClipToBounds = $true

    # обои
    $wall = New-LkBox -W $W -H $H -X 0 -Y 0
    $img = $null
    if ($s.wp -ne 'solid') { $img = Get-LookWallpaperBrush -Path ([string]$s.wpPath) }
    if ($s.wp -eq 'solid') { $wall.Background = Get-Brush '#2D4F73' }
    elseif ($img) { $wall.Background = $img }
    else {
        $gr = New-Object System.Windows.Controls.Grid
        $gr.Background = New-Object System.Windows.Media.LinearGradientBrush ([System.Windows.Media.ColorConverter]::ConvertFromString('#1C2A55')), ([System.Windows.Media.ColorConverter]::ConvertFromString('#0F1630')), 70
        foreach ($e in @(@('#5B8DEF', 0.7, 0.6, 480, 320), @('#7C5CE0', 0.25, 0.3, 400, 280))) {
            $el = New-Object System.Windows.Shapes.Ellipse
            $el.Width = $e[3]; $el.Height = $e[4]
            $rg = New-Object System.Windows.Media.RadialGradientBrush
            $c0 = [System.Windows.Media.ColorConverter]::ConvertFromString($e[0])
            $c1 = [System.Windows.Media.Color]::FromArgb(0, $c0.R, $c0.G, $c0.B)
            [void]$rg.GradientStops.Add((New-Object System.Windows.Media.GradientStop $c0, 0))
            [void]$rg.GradientStops.Add((New-Object System.Windows.Media.GradientStop $c1, 1))
            $el.Fill = $rg
            $el.HorizontalAlignment = 'Left'; $el.VerticalAlignment = 'Top'
            $el.Margin = New-Thickness ($W * $e[1] - $e[3] / 2), ($H * $e[2] - $e[4] / 2), 0, 0
            [void]$gr.Children.Add($el)
        }
        $wall.Child = $gr
    }
    Add-LkClick $wall 'desktop'
    $wall.Add_MouseRightButtonUp({ param($s2, $e) $e.Handled = $true; Select-LookZone 'context' })
    [void]$cv.Children.Add($wall)
    if (Test-LkZoneSel 'desktop') {
        $fr = New-LkBox -W $W -H $H -X 0 -Y 0
        $fr.BorderBrush = Get-Brush 'Accent'; $fr.BorderThickness = New-Thickness 3; $fr.IsHitTestVisible = $false
        [void]$cv.Children.Add($fr)
    }

    # значки рабочего стола
    if ($s.showIcons) {
        $isz = switch ($s.iconSize) { 'small' { 24 } 'large' { 46 } default { 34 } }
        $cellW = if ($s.iconSize -eq 'large') { 88 } else { 76 }
        $icons = New-Stack
        $defs = @(@('pc', 'Этот компьютер', '#3B82F6'), @('bin', 'Корзина', '#64748B'), @('user', 'Пользователь', '#F59E0B'), @('net', 'Сеть', '#10B981'), @('cp', 'Панель управления', '#8B5CF6'))
        foreach ($d in $defs) {
            if (-not $s[$d[0]]) { continue }
            $sp = New-Stack
            $sq = New-LkBox -W $isz -H $isz -Bg $d[2] -R ([Math]::Round($isz / 5))
            $inner = New-LkBox -W ($isz * 0.47) -H ($isz * 0.35) -R 3; $inner.BorderBrush = Get-Brush '#E6FFFFFF'; $inner.BorderThickness = New-Thickness 2
            $sq.Child = $inner
            [void]$sp.Children.Add($sq)
            $t = New-LkText -Text $d[1] -Size 11
            $t.TextTrimming = 'None'; $t.TextWrapping = 'Wrap'
            $t.HorizontalAlignment = 'Center'; $t.TextAlignment = 'Center'; $t.Margin = New-Thickness 0, 4, 0, 0
            $t.Effect = New-Object System.Windows.Media.Effects.DropShadowEffect -Property @{ BlurRadius = 3; ShadowDepth = 1; Opacity = 0.8 }
            [void]$sp.Children.Add($t)
            $cell = New-LkBox -W $cellW -Child $sp; $cell.Padding = New-Thickness 2, 5, 2, 5
            [void]$icons.Children.Add($cell)
        }
        if ($icons.Children.Count) { [void]$cv.Children.Add((New-LkZone -Child $icons -Zone 'icons' -X (10 + $ox) -Y (10 + $oy))) }
    }

    # окно Проводника
    $homeName = if ($w10) { 'Быстрый доступ' } else { 'Главная' }
    $win = New-LkBox -W 380 -H 236 -Bg $pal.Win -R 9
    if ($s.shadows) { $win.Effect = New-LkShadow }
    $wd = New-Object System.Windows.Controls.DockPanel
    $titleBg = if ($s.accentTitle) { $acc } else { $pal.Bar }
    $titleFg = if ($s.accentTitle) { '#FFFFFF' } else { $pal.Fg }
    $title = New-LkBox -H 30 -Bg $titleBg
    $title.CornerRadius = New-Object System.Windows.CornerRadius 9, 9, 0, 0
    $title.Padding = New-Thickness 10, 0, 10, 0
    $tdp = New-Object System.Windows.Controls.DockPanel
    $tr = New-LkText -Text '—   ▢   ✕' -Size 11 -Color $titleFg; [System.Windows.Controls.DockPanel]::SetDock($tr, 'Right'); [void]$tdp.Children.Add($tr)
    $ttl = if ($s.openTo -eq 'pc') { 'Этот компьютер' } elseif ($s.fullPath) { 'C:\Users\' + $env:USERNAME + '\Documents' } else { $homeName }
    [void]$tdp.Children.Add((New-LkText -Text $ttl -Size 12 -Color $titleFg))
    $title.Child = $tdp
    [System.Windows.Controls.DockPanel]::SetDock($title, 'Top'); [void]$wd.Children.Add($title)
    $side = New-Stack; $side.Width = 104
    $sideB = New-LkBox -Bg $pal.Side -Child $side; $sideB.Padding = New-Thickness 8
    $sideB.CornerRadius = New-Object System.Windows.CornerRadius 0, 0, 0, 9
    $sideItems = @(, @($homeName, $pal.Fg))
    if ($s.qaFreq) { $sideItems += , @('Загрузки', $pal.Sub); $sideItems += , @('Документы', $pal.Sub) }
    $sideItems += , @('Этот компьютер', $pal.Fg)
    foreach ($x in $sideItems) { $t = New-LkText -Text $x[0] -Size 11 -Color $x[1]; $t.Margin = New-Thickness 0, 0, 0, 7; [void]$side.Children.Add($t) }
    [System.Windows.Controls.DockPanel]::SetDock($sideB, 'Left'); [void]$wd.Children.Add($sideB)
    $files = New-Stack -Margin (6, 6, 6, 6)
    $fdefs = @(@('Отчёт', '.docx', 'Документ', '#2F6FDE', $false), @('Фото_отпуск', '.jpg', 'Рисунок', '#E0884A', $false), @('setup', '.exe', 'Приложение', '#7A8494', $false), @('desktop', '.ini', 'Системный', '#9AA3B2', $true))
    $rowH = if ($s.compact) { 24 } else { 28 }
    $i = 0
    foreach ($f in $fdefs) {
        if ($f[4] -and -not $s.hidden) { continue }
        $row = New-LkBox -H $rowH -R 5 -Bg $(if ($i -eq 0) { '#33' + $acc.TrimStart('#') } else { '#00000000' })
        $row.Padding = New-Thickness 8, 0, 8, 0
        if ($f[4]) { $row.Opacity = 0.55 }
        $rd = New-Object System.Windows.Controls.DockPanel
        if ($s.checkboxes) {
            $cb = New-LkBox -W 12 -H 12 -R 3 -Bg $(if ($i -eq 0) { $acc } else { '#00000000' }); $cb.BorderBrush = Get-Brush $(if ($i -eq 0) { $acc } else { $pal.Sub }); $cb.BorderThickness = New-Thickness 1.5; $cb.Margin = New-Thickness 0, 0, 8, 0
            [System.Windows.Controls.DockPanel]::SetDock($cb, 'Left'); [void]$rd.Children.Add($cb)
        }
        $ico = New-LkBox -W 14 -H 16 -Bg $f[3] -R 2; $ico.Margin = New-Thickness 0, 0, 8, 0
        [System.Windows.Controls.DockPanel]::SetDock($ico, 'Left'); [void]$rd.Children.Add($ico)
        $k = New-LkText -Text $f[2] -Size 11 -Color $pal.Sub; [System.Windows.Controls.DockPanel]::SetDock($k, 'Right'); [void]$rd.Children.Add($k)
        [void]$rd.Children.Add((New-LkText -Text ($f[0] + $(if ($s.ext) { $f[1] } else { '' })) -Size 12 -Color $pal.Fg))
        $row.Child = $rd
        [void]$files.Children.Add($row)
        $i++
    }
    [void]$wd.Children.Add($files)
    $win.Child = $wd
    [void]$cv.Children.Add((New-LkZone -Child $win -Zone 'explorer' -R 9 -X (210 + $ox) -Y (34 + $oy)))

    # меню правой кнопки (раздел «Проводник»)
    if ($ui.Cat -eq 'exp' -and -not $ui.Q) {
        $cm = New-Stack
        $cmb = New-LkBox -W 210 -Bg $(if ($dark) { '#2B2B2B' } else { '#F9F9F9' }) -R 8 -X (580 - $rx) -Y (40 + $oy) -Child $cm
        $cmb.Padding = New-Thickness 5
        if ($s.shadows) { $cmb.Effect = New-LkShadow 20 }
        if ($s.ctx -eq 'new' -and -not $w10) {
            $top = New-Stack -Orientation Horizontal -Margin (6, 4, 6, 6)
            for ($q = 0; $q -lt 4; $q++) { $bx = New-LkBox -W 26 -H 22 -R 4 -Bg '#33808080'; $bx.Margin = New-Thickness 0, 0, 4, 0; [void]$top.Children.Add($bx) }
            [void]$cm.Children.Add($top)
            $items = @(@('Вид', '›'), @('Сортировка', '›'), @('Создать', '›'), @('Параметры экрана', ''), @('Персонализация', ''), $null, @('Показать дополнительные параметры', '', 1))
        } else {
            $items = @(@('Вид', '›'), @('Сортировка', '›'), @('Обновить', ''), $null, @('Вставить', ''), @('Создать', '›'), $null, @('Параметры экрана', ''), @('Персонализация', ''))
        }
        foreach ($it in $items) {
            if ($null -eq $it) { $sep = New-LkBox -H 1 -Bg '#4D808080'; $sep.Margin = New-Thickness 6, 4, 6, 4; [void]$cm.Children.Add($sep); continue }
            $r = New-Object System.Windows.Controls.DockPanel; $r.Height = 24; $r.Margin = New-Thickness 10, 0, 10, 0
            $ar = New-LkText -Text $it[1] -Size 12 -Color $pal.Fg; [System.Windows.Controls.DockPanel]::SetDock($ar, 'Right'); [void]$r.Children.Add($ar)
            $tx = New-LkText -Text $it[0] -Size 12 -Color $pal.Fg; if ($it.Count -gt 2) { $tx.Opacity = 0.6 }
            [void]$r.Children.Add($tx)
            [void]$cm.Children.Add($r)
        }
        [void]$cv.Children.Add($cmb)
    }

    # меню Пуск (раздел «Пуск»)
    if ($ui.Cat -eq 'start' -and -not $ui.Q) {
        $tc = @($acc, '#2F8FDE', '#2E9E5B', '#5B5FC7', '#7A8494', '#4A5262', '#3B6FD8', '#E0884A', '#8764B8', '#10893E', '#CA5010', '#2F8FDE', '#2E9E5B', '#5B5FC7', '#7A8494', '#4A5262', '#3B6FD8', '#E0884A')
        $lines = @()
        if ($s.recentApps) { $lines += , @('Недавно добавленные', 1); $lines += , @('Paint.NET', 0) }
        if ($s.mostUsed) { $lines += , @('Часто используемые', 1); $lines += , @('Браузер', 0); $lines += , @('Word', 0) }
        if ($w10) {
            if ($s.appList) { $lines += , @('А', 1); $lines += , @('Будильники и часы', 0); $lines += , @('К', 1); $lines += , @('Калькулятор', 0) }
            $full = ($s.startSize -eq 'full'); $compact = ($s.startSize -eq 'compact')
            $sw = if ($full) { $W - $(if ($vert) { $vW } else { 0 }) } elseif ($compact) { 230 } else { 420 }
            $sh = if ($full) { $H - $(if (-not $vert) { $tbH } else { 0 }) } else { 300 }
            $sx = if ($pos -eq 'left') { $vW } elseif ($pos -eq 'right') { $W - $vW - $sw } else { 0 }
            if ($full -and $pos -ne 'left') { $sx = 0 }
            $sy = if ($pos -eq 'top') { $tbH } elseif ($pos -eq 'bottom') { $H - $tbH - $sh } else { $H - $sh }
            $st = New-Object System.Windows.Controls.DockPanel
            $stb = New-LkBox -W $sw -H $sh -Bg $pal.Menu -X $sx -Y $sy -Child $st
            if ($s.shadows) { $stb.Effect = New-LkShadow }
            $rail = New-Stack; $rail.VerticalAlignment = 'Bottom'; $rail.Margin = New-Thickness 0, 0, 0, 12
            foreach ($q in 1..3) { $o = New-LkBox -W 16 -H 16 -R 3; $o.BorderBrush = Get-Brush $pal.MenuFg; $o.BorderThickness = New-Thickness 1.5; $o.Opacity = 0.7; $o.Margin = New-Thickness 0, 10, 0, 0; [void]$rail.Children.Add($o) }
            $railB = New-LkBox -W 44 -Bg $pal.MenuSide -Child $rail
            [System.Windows.Controls.DockPanel]::SetDock($railB, 'Left'); [void]$st.Children.Add($railB)
            if ($s.appList -or $compact -or $lines.Count) {
                $l = New-Stack -Margin (12, 12, 12, 12); $l.Width = 150
                foreach ($x in $lines) { $t = New-LkText -Text $x[0] -Size 11 -Color $pal.MenuFg -Weight $(if ($x[1]) { 'SemiBold' } else { 'Normal' }); $t.Margin = New-Thickness 0, 0, 0, 8; [void]$l.Children.Add($t) }
                [System.Windows.Controls.DockPanel]::SetDock($l, 'Left'); [void]$st.Children.Add($l)
            }
            if (-not $compact) {
                $tiles = New-Object System.Windows.Controls.WrapPanel; $tiles.Margin = New-Thickness 10
                $n = if ($full) { 18 } else { 6 }
                for ($q = 0; $q -lt $n; $q++) { $tl = New-LkBox -W 64 -H 64 -Bg $tc[$q] -R 2; $tl.Margin = New-Thickness 0, 0, 4, 4; [void]$tiles.Children.Add($tl) }
                if ($s.tips) {
                    $ad = New-LkBox -W 64 -H 64 -R 2 -Child (New-Object System.Windows.Controls.TextBlock -Property @{ Text = 'Реклама'; FontSize = 10; Foreground = (Get-Brush '#E06C6C'); TextWrapping = 'Wrap' })
                    $ad.BorderBrush = Get-Brush '#E06C6C'; $ad.BorderThickness = New-Thickness 1; $ad.Padding = New-Thickness 5; $ad.Margin = New-Thickness 0, 0, 4, 4
                    [void]$tiles.Children.Add($ad)
                }
                [void]$st.Children.Add($tiles)
            } else { [void]$st.Children.Add((New-LkBox)) }
            [void]$cv.Children.Add($stb)
        } else {
            $st = New-Stack
            $sx = if ($s.align -eq 'center') { ($W - 360) / 2 } else { 8 }
            $stb = New-LkBox -W 360 -Bg $pal.Menu -R 9 -X $sx -Y 0 -Child $st
            $stb.Padding = New-Thickness 14
            if ($s.shadows) { $stb.Effect = New-LkShadow }
            $sb = New-LkBox -H 28 -R 14 -Bg $pal.MenuSide -Child (New-LkText -Text 'Поиск приложений и файлов' -Size 11 -Color $pal.MenuFg); $sb.Padding = New-Thickness 12, 0, 12, 0; $sb.Child.Opacity = 0.7
            [void]$st.Children.Add($sb)
            $h1 = New-LkText -Text 'Закреплено' -Size 12 -Color $pal.MenuFg -Weight 'SemiBold'; $h1.Margin = New-Thickness 0, 10, 0, 8; [void]$st.Children.Add($h1)
            $pg = New-Object System.Windows.Controls.Primitives.UniformGrid; $pg.Columns = 6
            $n = switch ($s.startSize) { 'pins' { 18 } 'recs' { 6 } default { 12 } }
            for ($q = 0; $q -lt $n; $q++) { $sq = New-LkBox -W 28 -H 28 -R 7 -Bg $tc[$q]; $sq.Margin = New-Thickness 0, 0, 0, 8; [void]$pg.Children.Add($sq) }
            [void]$st.Children.Add($pg)
            if ($s.tips) {
                $ad = New-LkBox -R 7 -Child (New-LkText -Text 'Реклама: «Попробуйте новую игру из Store»' -Size 11 -Color '#E06C6C')
                $ad.BorderBrush = Get-Brush '#E06C6C'; $ad.BorderThickness = New-Thickness 1; $ad.Padding = New-Thickness 10, 6, 10, 6; $ad.Margin = New-Thickness 0, 4, 0, 4
                [void]$st.Children.Add($ad)
            }
            $rec = @()
            if ($s.recentApps) { $rec += , @('Paint.NET - недавно установлено', '#8764B8') }
            if ($s.recentFiles) { $rec += , @('Отчёт - открыт вчера', '#2F6FDE'); $rec += , @('Таблица расходов - 2 дня назад', '#2E9E5B') }
            if ($s.startSize -eq 'recs' -and $s.recentFiles) { $rec += , @('Фото_отпуск - на прошлой неделе', '#E0884A') }
            if ($rec.Count) {
                $h2 = New-LkText -Text 'Рекомендуем' -Size 12 -Color $pal.MenuFg -Weight 'SemiBold'; $h2.Margin = New-Thickness 0, 8, 0, 6; [void]$st.Children.Add($h2)
                foreach ($x in $rec) {
                    $r = New-Stack -Orientation Horizontal -Margin (0, 0, 0, 6)
                    [void]$r.Children.Add((New-LkBox -W 20 -H 20 -R 5 -Bg $x[1]))
                    $tt = New-LkText -Text $x[0] -Size 11 -Color $pal.MenuFg; $tt.Margin = New-Thickness 8, 0, 0, 0; [void]$r.Children.Add($tt)
                    [void]$st.Children.Add($r)
                }
            }
            $stb.Measure((New-Object System.Windows.Size 360, 1000))
            [System.Windows.Controls.Canvas]::SetTop($stb, $H - $tbH - 8 - $stb.DesiredSize.Height)
            [void]$cv.Children.Add($stb)
        }
    }

    # панель задач
    $tbSel = Test-LkZoneSel 'taskbar'
    if ($hide) {
        # спрятанная панель - тонкая полоска у края
        $strip = if ($vert) { New-LkBox -W 6 -H $H -Bg $pal.Tb -X $(if ($pos -eq 'left') { 0 } else { $W - 6 }) -Y 0 } else { New-LkBox -W $W -H 6 -Bg $pal.Tb -X 0 -Y $(if ($pos -eq 'top') { 0 } else { $H - 6 }) }
        Add-LkClick $strip 'taskbar'
        if ($tbSel) { $strip.BorderBrush = Get-Brush 'Accent'; $strip.BorderThickness = New-Thickness 2 }
        [void]$cv.Children.Add($strip)
        $hint = New-LkBox -R 6 -Bg '#CC14161B' -Child (New-LkText -Text 'Панель спрятана - появится при наведении мыши к краю' -Size 11 -Color '#E8EAF0')
        $hint.Padding = New-Thickness 10, 5, 10, 5; $hint.IsHitTestVisible = $false
        $hint.Measure((New-Object System.Windows.Size 800, 100))
        [System.Windows.Controls.Canvas]::SetLeft($hint, ($W - $hint.DesiredSize.Width) / 2)
        [System.Windows.Controls.Canvas]::SetTop($hint, $(if ($pos -eq 'top') { 12 } else { $H - 40 }))
        [void]$cv.Children.Add($hint)
    } else {
        if ($vert) { $tb = New-LkBox -W $vW -H $H -Bg $pal.Tb -X $(if ($pos -eq 'left') { 0 } else { $W - $vW }) -Y 0 }
        else { $tb = New-LkBox -W $W -H $tbH -Bg $pal.Tb -X 0 -Y $(if ($pos -eq 'top') { 0 } else { $H - $tbH }) }
        Add-LkClick $tb 'taskbar'
        if ($tbSel) { $tb.BorderBrush = Get-Brush 'Accent'; $tb.BorderThickness = New-Thickness 2 }
        $fg = $pal.TbFg
        $dp = New-Object System.Windows.Controls.DockPanel
        $dp.Margin = if ($vert) { New-Thickness 0, 0, 0, 6 } else { New-Thickness $(if ($w10) { 0 } else { 8 }), 0, 8, 0 }
        $iH = if ($vert) { 40 } elseif ($w10) { $tbH } else { 36 }; $iR = if ($w10) { 0 } else { 6 }
        $iW = if ($vert) { $vW } elseif ($w10) { if ($s.small) { 34 } else { 46 } } else { 36 }
        # трей и часы
        $tray = New-Stack -Orientation $(if ($vert) { 'Vertical' } else { 'Horizontal' })
        $tray.VerticalAlignment = 'Center'
        if ($vert) { $tray.HorizontalAlignment = 'Center' }
        $trayTxt = if ($s.trayAll -and $w10) { @('Steam', 'Discord', 'РУС') } else { @('^', 'РУС') }
        foreach ($tt in $trayTxt) { $t1 = New-LkText -Text $tt -Size 11 -Color $fg; $t1.Opacity = 0.8; $t1.Margin = if ($vert) { New-Thickness 0, 0, 0, 6 } else { New-Thickness 5, 0, 5, 0 }; if ($vert) { $t1.HorizontalAlignment = 'Center' }; [void]$tray.Children.Add($t1) }
        $clk = New-Stack
        $ct = New-LkText -Text $(if ($s.seconds) { '14:32:07' } else { '14:32' }) -Size 11 -Color $fg; $ct.HorizontalAlignment = 'Right'; [void]$clk.Children.Add($ct)
        if (-not ($w10 -and $s.small -and -not $vert)) { $cd = New-LkText -Text $(if ($vert) { '30.11' } else { '30.11.2026' }) -Size 11 -Color $fg; $cd.HorizontalAlignment = 'Right'; [void]$clk.Children.Add($cd) }
        $clkB = New-LkBox -Child $clk; $clkB.Padding = New-Thickness 6, 0, 6, 0; $clkB.VerticalAlignment = 'Center'
        [void]$tray.Children.Add((New-LkZone -Child $clkB -Zone 'clock' -R 4))
        if (-not $w10 -and $s.showDesk) { $sd = New-LkBox -W 1 -H 28 -Bg '#80808080'; $sd.Margin = New-Thickness 4, 0, 0, 0; [void]$tray.Children.Add($sd) }
        [System.Windows.Controls.DockPanel]::SetDock($tray, $(if ($vert) { 'Bottom' } else { 'Right' })); [void]$dp.Children.Add($tray)
        $weather = {
            param($long)
            $sp = New-Stack -Orientation Horizontal
            [void]$sp.Children.Add((New-LkBox -W 16 -H 16 -R 8 -Bg '#F2B33D'))
            $t = New-LkText -Text $(if ($long) { '8° Облачно' } else { '8°' }) -Size 11 -Color $fg; $t.Margin = New-Thickness 6, 0, 0, 0; [void]$sp.Children.Add($t)
            New-LkTbItem -Content $sp -H $iH -MinW $iW -R $iR
        }
        if ($s.widgets -and -not $w10 -and $s.align -eq 'center') { $wl = & $weather $true; [System.Windows.Controls.DockPanel]::SetDock($wl, 'Left'); [void]$dp.Children.Add($wl) }
        $grp = New-Stack -Orientation $(if ($vert) { 'Vertical' } else { 'Horizontal' })
        $grp.HorizontalAlignment = if ($vert) { 'Center' } elseif ($s.align -eq 'center' -and -not $w10) { 'Center' } else { 'Left' }
        $grp.VerticalAlignment = if ($vert) { 'Top' } else { 'Center' }
        $startBox = New-LkBox -H $iH -R $iR -Child (New-LkWinLogo -Color $(if ($w10) { $fg } else { $acc }) -Size $(if ($w10 -and $s.small) { 14 } else { 18 }))
        $startBox.MinWidth = $iW; $startBox.Padding = New-Thickness 6, 0, 6, 0; $startBox.Child.HorizontalAlignment = 'Center'; $startBox.Child.VerticalAlignment = 'Center'
        [void]$grp.Children.Add((New-LkZone -Child $startBox -Zone 'start' -R $iR))
        $mag = { $p = New-Object System.Windows.Shapes.Path; $p.Data = [System.Windows.Media.Geometry]::Parse('M7,2.5 A4.5,4.5 0 1 1 7,11.5 A4.5,4.5 0 1 1 7,2.5 M10.5,10.5 L14,14'); $p.Stroke = Get-Brush $fg; $p.StrokeThickness = 1.6; $p.Width = 16; $p.Height = 16; $p }
        # На боковой панели Windows показывает поиск значком, даже если выбрано поле.
        if ($s.search -eq 'icon' -or ($vert -and $s.search -eq 'box')) { [void]$grp.Children.Add((New-LkTbItem -Content (& $mag) -H $iH -MinW $iW -R $iR)) }
        elseif ($s.search -eq 'box') {
            $sp = New-Stack -Orientation Horizontal
            [void]$sp.Children.Add((& $mag))
            $t = New-LkText -Text $(if ($w10) { 'Введите здесь текст для поиска' } else { 'Поиск' }) -Size 11 -Color $pal.TbSub; $t.Margin = New-Thickness 8, 0, 0, 0; [void]$sp.Children.Add($t)
            $sb = New-LkBox -W $(if ($w10) { if ($s.small) { 200 } else { 240 } } else { 160 }) -H $(if ($w10) { $tbH } else { 30 }) -R $(if ($w10) { 0 } else { 15 }) -Bg $pal.TbBox -Child $sp
            $sp.VerticalAlignment = 'Center'; $sb.Padding = New-Thickness 12, 0, 12, 0; $sb.Margin = New-Thickness 2, 0, 2, 0
            Add-LkClick $sb 'taskbar'
            [void]$grp.Children.Add($sb)
        }
        if ($s.taskview) {
            $tv = New-Object System.Windows.Controls.Canvas; $tv.Width = 18; $tv.Height = 16
            foreach ($rr in @(@(1, 3), @(7, 1))) { $r = New-Object System.Windows.Shapes.Rectangle; $r.Width = 10; $r.Height = 10; $r.RadiusX = 2; $r.RadiusY = 2; $r.Stroke = Get-Brush $fg; $r.StrokeThickness = 1.4; [System.Windows.Controls.Canvas]::SetLeft($r, $rr[0]); [System.Windows.Controls.Canvas]::SetTop($r, $rr[1]); [void]$tv.Children.Add($r) }
            [void]$grp.Children.Add((New-LkTbItem -Content $tv -H $iH -MinW $iW -R $iR))
        }
        if ($s.chat) {
            if ($w10) { $ch = New-LkBox -W 14 -H 14 -R 7; $ch.BorderBrush = Get-Brush $fg; $ch.BorderThickness = New-Thickness 2 }
            else { $ch = New-LkBox -W 18 -H 18 -R 6 -Bg '#8E6BF0' }
            [void]$grp.Children.Add((New-LkTbItem -Content $ch -H $iH -MinW $iW -R $iR))
        }
        $labels = ($s.combine -ne 'always' -and -not $vert)
        $pi = 0
        foreach ($p in @(@('#F2B33D', 'Проводник'), @('#2F8FDE', 'Браузер'), @('#3B6FD8', 'Почта'), @('#5B5FC7', 'Магазин'))) {
            $sz = if ($w10 -and $s.small) { 16 } else { 20 }
            $sq = New-LkBox -W $sz -H $sz -R $(if ($w10) { 2 } else { 5 }) -Bg $p[0]
            if ($labels) {
                $c = New-Stack -Orientation Horizontal
                [void]$c.Children.Add($sq)
                $lt = New-LkText -Text $p[1] -Size 11 -Color $fg; $lt.Margin = New-Thickness 6, 0, 0, 0; [void]$c.Children.Add($lt)
            } else { $c = $sq }
            $g = New-Object System.Windows.Controls.Grid
            $g.Height = $iH
            $c.VerticalAlignment = 'Center'
            [void]$g.Children.Add($c)
            $ulW = if ($pi -eq 0) { if ($labels) { 60 } elseif ($w10) { $iW - 4 } else { 14 } } else { if ($w10) { 0 } else { 5 } }
            $ul = New-LkBox -W $ulW -H $(if ($w10) { 2 } else { 3 }) -R 1 -Bg $acc
            $ul.VerticalAlignment = 'Bottom'; $ul.Margin = New-Thickness 0, 0, 0, $(if ($w10) { 0 } else { 2 })
            [void]$g.Children.Add($ul)
            [void]$grp.Children.Add((New-LkTbItem -Content $g -H $iH -MinW $iW -R $iR))
            $pi++
        }
        if ($s.widgets -and ($w10 -or $s.align -eq 'left')) { [void]$grp.Children.Add((& $weather ($w10 -and -not $vert))) }
        $hold = New-Object System.Windows.Controls.Grid
        [void]$hold.Children.Add($grp)
        [void]$dp.Children.Add($hold)
        $tb.Child = $dp
        [void]$cv.Children.Add($tb)
    }

    $outer = New-LkBox -W $W -H $H -R 10 -Child $cv
    $outer.ClipToBounds = $true
    $cv.Clip = New-Object System.Windows.Media.RectangleGeometry (New-Object System.Windows.Rect 0, 0, $W, $H), 10, 10
    return $outer
}
