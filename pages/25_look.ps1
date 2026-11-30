# PAGE: look
# TITLE: Внешний вид
# ICON: monitor
# ORDER: 25
# BADGE: BETA

# Вкладка «Внешний вид»: живой пример рабочего стола. Клик по элементу -
# справа его настройки. На ПК ничего не меняется до «Применить»; перед
# записью сохраняется снимок старых значений (откат - на странице «История»).
# Версию Windows берём из $WinInfo (core\Config.ps1). Константы - функциями:
# фоновые потоки не видят $script:.

$script:LkUi = $null

# --- Данные: пути, значения по умолчанию, пресеты ---

function Get-LookPaths {
    return @{
        Adv    = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
        Pers   = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
        Desk   = 'HKCU:\Control Panel\Desktop'
        Metr   = 'HKCU:\Control Panel\Desktop\WindowMetrics'
        Colors = 'HKCU:\Control Panel\Colors'
        Wps    = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Wallpapers'
        Vfx    = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects'
        Icons  = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel'
        Search = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search'
        Cdm    = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
        Dwm    = 'HKCU:\Software\Microsoft\Windows\DWM'
        Accent = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent'
        Feeds  = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Feeds'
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

function Get-LookKeys {
    return @('theme', 'accent', 'wp', 'transp', 'anim', 'pc', 'bin', 'user', 'net', 'cp', 'pos', 'align', 'search', 'taskview', 'widgets', 'chat', 'small',
             'recommended', 'tips', 'seconds', 'ext', 'hidden', 'openTo', 'ctx')
}

function Get-LookLabels {
    return @{ theme = 'Тема'; accent = 'Цвет акцента'; wp = 'Обои'; transp = 'Прозрачность'; anim = 'Анимации'
        pc = '«Этот компьютер»'; bin = 'Корзина'; user = 'Папка пользователя'; net = 'Сеть'; cp = 'Панель управления'
        pos = 'Положение панели задач'; align = 'Выравнивание панели'; search = 'Поиск'; taskview = 'Представление задач'; widgets = 'Виджеты'; chat = 'Copilot / Кортана'; small = 'Маленькие значки'
        recommended = 'Рекомендуемое в Пуске'; tips = 'Реклама в Пуске'; seconds = 'Секунды на часах'
        ext = 'Расширения файлов'; hidden = 'Скрытые файлы'; openTo = 'Проводник открывает'; ctx = 'Меню правой кнопки' }
}

function Get-LookAccents { return @('#0078D4', '#10893E', '#CA5010', '#E3008C', '#8764B8', '#68768A') }

function Get-LookDefaults {
    param([int]$Os = 11, [int]$Build = 0)
    $w10 = ($Os -eq 10)
    return @{ theme = 'light'; accent = '#0078D4'; wp = 'image'; transp = $true; anim = $true
        pc = $false; bin = $true; user = $false; net = $false; cp = $false
        pos = 'bottom'; align = $(if ($w10) { 'left' } else { 'center' }); search = 'box'; taskview = $true; widgets = $true
        chat = $(if ($w10) { $true } else { $Build -lt 26100 }); small = $false
        recommended = $true; tips = $true; seconds = $false
        ext = $false; hidden = $false; openTo = 'home'; ctx = $(if ($w10) { 'classic' } else { 'new' }) }
}

function Get-LookPresets {
    param([int]$Os = 11, [int]$Build = 0)
    $w10 = ($Os -eq 10)
    return @(
        @{ Id = 'clean'; Name = 'Чисто и удобно'
           Desc = $(if ($w10) { 'Тёмная тема, без новостей, Кортаны и рекламы, поиск значком, видны расширения' } else { 'Тёмная тема, панель слева, без виджетов, Copilot и рекламы, видны расширения' })
           Set = @{ theme = 'dark'; align = 'left'; search = 'icon'; taskview = $false; widgets = $false; chat = $false; pc = $true; tips = $false; recommended = $false; ext = $true; openTo = 'pc'; ctx = 'classic' } }
        @{ Id = 'classic'; Name = 'Классика'
           Desc = $(if ($w10) { 'Как в Windows 7: маленькие значки панели, значки на рабочем столе, без лишних кнопок' } else { 'Как в Windows 7/10: панель слева, значки на рабочем столе, классическое меню ПКМ' })
           Set = @{ theme = 'light'; align = 'left'; search = 'hidden'; taskview = $false; widgets = $false; chat = $false; small = $w10; pc = $true; user = $true; cp = $true; tips = $false; ext = $true; openTo = 'pc'; ctx = 'classic'; transp = $false; seconds = $true } }
        @{ Id = 'potato'; Name = 'Для слабого ПК'; Desc = 'Без прозрачности и анимаций, однотонные обои, ничего лишнего в фоне'
           Set = @{ wp = 'solid'; transp = $false; anim = $false; widgets = $false; chat = $false; search = 'icon'; taskview = $false; tips = $false; recommended = $false; ctx = 'classic'; ext = $true } }
        @{ Id = 'def'; Name = 'Как в Windows'; Desc = ('Стандартный вид Windows ' + $Os + ' - всё как после установки'); Set = (Get-LookDefaults -Os $Os -Build $Build) }
    )
}

function Get-LookOptions {
    # Настройки выбранного элемента. Kind: seg | tog | color | info.
    param([string]$Zone, [int]$Os = 11)
    $w10 = ($Os -eq 10)
    $seg = { param($k, $l, $h, $ch) @{ Kind = 'seg'; Key = $k; Label = $l; Hint = $h; Choices = $ch } }
    $tog = { param($k, $l, $h) @{ Kind = 'tog'; Key = $k; Label = $l; Hint = $h } }
    switch ($Zone) {
        'desktop' { return @(
            (& $seg 'theme' 'Тема' 'Цвет окон, панели задач и меню Пуск' @(@('light', 'Светлая'), @('dark', 'Тёмная')))
            @{ Kind = 'color'; Key = 'accent'; Label = 'Цвет акцента'; Hint = 'Кнопки, выделение, подчёркивание открытых программ' }
            (& $seg 'wp' 'Обои' 'Однотонный фон чуть быстрее на слабых ПК' @(@('image', 'Картинка'), @('solid', 'Один цвет')))
            (& $tog 'transp' 'Прозрачность' 'Эффект стекла у панели и меню. Выкл - быстрее')
            (& $tog 'anim' 'Анимации' 'Плавное открытие окон и меню. Выкл - отзывчивее')) }
        'icons' { return @(
            (& $tog 'pc' 'Этот компьютер' 'Значок со всеми дисками')
            (& $tog 'bin' 'Корзина' '')
            (& $tog 'user' 'Папка пользователя' 'Документы, Загрузки и т.д.')
            (& $tog 'net' 'Сеть' 'Компьютеры в локальной сети')
            (& $tog 'cp' 'Панель управления' 'Классические настройки Windows')) }
        'taskbar' {
            if ($w10) { return @(
                (& $seg 'pos' 'Положение на экране' 'С какой стороны экрана стоит панель задач' @(@('bottom', 'Снизу'), @('top', 'Сверху'), @('left', 'Слева'), @('right', 'Справа')))
                (& $tog 'small' 'Маленькие значки' 'Панель задач становится тоньше, как в Windows 7')
                (& $seg 'search' 'Поиск' 'Поле поиска занимает пол-панели' @(@('hidden', 'Скрыть'), @('icon', 'Значок'), @('box', 'Поле')))
                (& $tog 'taskview' 'Представление задач' 'Кнопка переключения окон и рабочих столов')
                (& $tog 'widgets' 'Новости и интересы' 'Погода и лента новостей. Работают в фоне')
                (& $tog 'chat' 'Кортана' 'Кнопка голосового помощника')) }
            return @(
                (& $seg 'align' 'Расположение значков' 'Слева - как в Windows 10' @(@('left', 'Слева'), @('center', 'По центру')))
                (& $seg 'search' 'Поиск' 'Поле поиска занимает много места' @(@('hidden', 'Скрыть'), @('icon', 'Значок'), @('box', 'Поле')))
                (& $tog 'taskview' 'Представление задач' 'Кнопка переключения окон и рабочих столов')
                (& $tog 'widgets' 'Виджеты' 'Погода и новости. Работают в фоне')
                (& $tog 'chat' 'Copilot' 'Кнопка ИИ-помощника Microsoft. В новых версиях Windows её может уже не быть')
                @{ Kind = 'info'; Label = 'Положение на экране'; Hint = 'Windows 11 держит панель задач только снизу - перенести её вверх или вбок система не даёт.' }) }
        'start' {
            if ($w10) { return @(
                (& $tog 'recommended' 'Часто используемые' 'Список частых и недавних программ и файлов')
                (& $tog 'tips' 'Реклама и предложения' 'Плитки с играми и приложениями от Microsoft')) }
            return @(
                (& $tog 'recommended' 'Рекомендуемое' 'Недавние файлы и программы в Пуске')
                (& $tog 'tips' 'Реклама и советы' 'Предложения приложений от Microsoft')) }
        'clock' { return @((& $tog 'seconds' 'Показывать секунды' 'Часы с секундами на панели задач')) }
        'explorer' { return @(
            (& $tog 'ext' 'Расширения файлов' 'Видно .exe, .docx - легче заметить вирус «фото.jpg.exe»')
            (& $tog 'hidden' 'Скрытые файлы' 'Показывать системные и скрытые файлы')
            (& $seg 'openTo' 'Открывать в' 'Что показывать при запуске Проводника' @(@('home', $(if ($w10) { 'Быстрый доступ' } else { 'Главная' })), @('pc', 'Этот компьютер')))) }
        'context' {
            if ($w10) { return @(@{ Kind = 'info'; Label = 'Меню правой кнопки'; Hint = 'В Windows 10 меню уже классическое - менять нечего.' }) }
            return @((& $seg 'ctx' 'Меню правой кнопки' 'Классическое - сразу все пункты, без «Показать дополнительные параметры»' @(@('classic', 'Классическое'), @('new', 'Новое')))) }
    }
    return @()
}

# --- Реестр: чтение и запись ---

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

function Get-LookState {
    # Текущий вид этого ПК (HKCU того, кто запустил PotatoPC).
    param([int]$Os = 11, [int]$Build = 0)
    $P = Get-LookPaths
    $w10 = ($Os -eq 10)
    $d = Get-LookDefaults -Os $Os -Build $Build
    $s = @{}
    $s.theme = if ([int](Get-LookReg $P.Pers 'AppsUseLightTheme' 1) -eq 0) { 'dark' } else { 'light' }
    $s.transp = ([int](Get-LookReg $P.Pers 'EnableTransparency' 1) -ne 0)
    $ac = Get-LookReg $P.Dwm 'AccentColor' $null
    $s.accent = if ($null -ne $ac) { try { ConvertFrom-LookAbgr $ac } catch { $d.accent } } else { $d.accent }
    $wpPath = [string](Get-LookReg $P.Desk 'Wallpaper' '')
    $s.wp = if ($wpPath) { 'image' } else { 'solid' }
    $s.wpPath = $wpPath
    $s.anim = ([string](Get-LookReg $P.Metr 'MinAnimate' '1') -ne '0')
    $ids = Get-LookIconIds
    foreach ($k in $ids.Keys) {
        $v = Get-LookReg $P.Icons $ids[$k] $null
        $s[$k] = if ($null -eq $v) { [bool]$d[$k] } else { ([int]$v -eq 0) }
    }
    $s.pos = 'bottom'
    if ($w10) {
        $st = Get-LookReg $P.Stuck 'Settings' $null
        if ($st -is [byte[]] -and $st.Length -gt 12) { $s.pos = switch ([int]$st[12]) { 0 { 'left' } 1 { 'top' } 2 { 'right' } default { 'bottom' } } }
    }
    $s.align = if ($w10) { 'left' } elseif ([int](Get-LookReg $P.Adv 'TaskbarAl' 1) -eq 0) { 'left' } else { 'center' }
    $sm = [int](Get-LookReg $P.Search 'SearchboxTaskbarMode' 2)
    $s.search = switch ($sm) { 0 { 'hidden' } 1 { 'icon' } default { 'box' } }
    $s.taskview = ([int](Get-LookReg $P.Adv 'ShowTaskViewButton' 1) -ne 0)
    if ($w10) {
        $off = ($null -ne (Get-LookReg $P.PolFeeds 'EnableFeeds' $null) -and [int](Get-LookReg $P.PolFeeds 'EnableFeeds' 1) -eq 0)
        $s.widgets = (-not $off) -and ([int](Get-LookReg $P.Feeds 'ShellFeedsTaskbarViewMode' 0) -ne 2)
        $s.chat = ([int](Get-LookReg $P.Adv 'ShowCortanaButton' 1) -ne 0)
    } else {
        $off = ($null -ne (Get-LookReg $P.PolDsh 'AllowNewsAndInterests' $null) -and [int](Get-LookReg $P.PolDsh 'AllowNewsAndInterests' 1) -eq 0)
        $s.widgets = (-not $off) -and ([int](Get-LookReg $P.Adv 'TaskbarDa' 1) -ne 0)
        $cp = Get-LookReg $P.Adv 'ShowCopilotButton' $null
        $s.chat = if ($null -eq $cp) { [bool]$d.chat } else { ([int]$cp -ne 0) }
    }
    $s.small = $w10 -and ([int](Get-LookReg $P.Adv 'TaskbarSmallIcons' 0) -ne 0)
    $s.recommended = ([int](Get-LookReg $P.Adv 'Start_TrackDocs' 1) -ne 0)
    $s.tips = ([int](Get-LookReg $P.Cdm 'SubscribedContent-338388Enabled' 1) -ne 0)
    $s.seconds = ([int](Get-LookReg $P.Adv 'ShowSecondsInSystemClock' 0) -ne 0)
    $s.ext = ([int](Get-LookReg $P.Adv 'HideFileExt' 1) -eq 0)
    $s.hidden = ([int](Get-LookReg $P.Adv 'Hidden' 2) -eq 1)
    $s.openTo = if ([int](Get-LookReg $P.Adv 'LaunchTo' 2) -eq 1) { 'pc' } else { 'home' }
    $s.ctx = if ($w10) { 'classic' } elseif (Test-Path -LiteralPath ($P.Ctx + '\InprocServer32')) { 'classic' } else { 'new' }
    return $s
}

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
    return $bytes
}

function Get-LookOps {
    # Что записать в реестр для одной настройки. Op: @{ P; N; V; T } | @{ P; N; Del } | @{ Ctx = 'on'|'off' }. Soft - ошибку не считаем провалом.
    param([string]$Key, $Value, [int]$Os = 11, [string]$WpPath = '')
    $P = Get-LookPaths
    $w10 = ($Os -eq 10)
    $b = { param($x) if ($x) { 1 } else { 0 } }
    switch ($Key) {
        'theme' { $v = if ($Value -eq 'light') { 1 } else { 0 }; return @(@{ P = $P.Pers; N = 'AppsUseLightTheme'; V = $v; T = 'DWord' }, @{ P = $P.Pers; N = 'SystemUsesLightTheme'; V = $v; T = 'DWord' }) }
        'transp' { return @(@{ P = $P.Pers; N = 'EnableTransparency'; V = (& $b $Value); T = 'DWord' }) }
        'accent' {
            $c = [System.Windows.Media.ColorConverter]::ConvertFromString([string]$Value)
            $pal = Get-LookAccentPalette -Hex ([string]$Value)
            $abgr = ConvertTo-LookDword ([uint32](4278190080 + [int]$c.B * 65536 + [int]$c.G * 256 + [int]$c.R))
            $dark = ConvertTo-LookDword ([uint32](4278190080 + [int]$pal[18] * 65536 + [int]$pal[17] * 256 + [int]$pal[16]))
            $argb = ConvertTo-LookDword ([uint32](3288334336 + [int]$c.R * 65536 + [int]$c.G * 256 + [int]$c.B))
            return @(
                @{ P = $P.Accent; N = 'AccentPalette'; V = $pal; T = 'Binary' }
                @{ P = $P.Accent; N = 'AccentColorMenu'; V = $abgr; T = 'DWord' }
                @{ P = $P.Accent; N = 'StartColorMenu'; V = $dark; T = 'DWord' }
                @{ P = $P.Dwm; N = 'AccentColor'; V = $abgr; T = 'DWord' }
                @{ P = $P.Dwm; N = 'ColorizationColor'; V = $argb; T = 'DWord' }
                @{ P = $P.Dwm; N = 'ColorizationAfterglow'; V = $argb; T = 'DWord' }
                @{ P = $P.Desk; N = 'AutoColorization'; V = 0; T = 'DWord'; Soft = $true }) }
        'wp' {
            if ($Value -eq 'solid') {
                return @(@{ P = $P.Desk; N = 'Wallpaper'; V = ''; T = 'String' }, @{ P = $P.Colors; N = 'Background'; V = '45 79 115'; T = 'String' }, @{ P = $P.Wps; N = 'BackgroundType'; V = 1; T = 'DWord'; Soft = $true })
            }
            $path = $WpPath
            if (-not $path) {
                foreach ($f in @('Web\Wallpaper\Windows\img19.jpg', 'Web\Wallpaper\Windows\img0.jpg')) { $x = Join-Path $env:WINDIR $f; if (Test-Path -LiteralPath $x) { $path = $x; break } }
            }
            return @(@{ P = $P.Desk; N = 'Wallpaper'; V = [string]$path; T = 'String' }, @{ P = $P.Wps; N = 'BackgroundType'; V = 0; T = 'DWord'; Soft = $true })
        }
        'anim' { return @(@{ P = $P.Metr; N = 'MinAnimate'; V = $(if ($Value) { '1' } else { '0' }); T = 'String' }, @{ P = $P.Adv; N = 'TaskbarAnimations'; V = (& $b $Value); T = 'DWord' }, @{ P = $P.Vfx; N = 'VisualFXSetting'; V = 3; T = 'DWord'; Soft = $true }) }
        { $_ -in 'pc', 'bin', 'user', 'net', 'cp' } {
            $id = (Get-LookIconIds)[$Key]
            return @(@{ P = $P.Icons; N = $id; V = $(if ($Value) { 0 } else { 1 }); T = 'DWord' }, @{ P = ($P.Icons -replace 'NewStartPanel$', 'ClassicStartMenu'); N = $id; V = $(if ($Value) { 0 } else { 1 }); T = 'DWord'; Soft = $true })
        }
        'pos' {
            # StuckRects3\Settings: 12-й байт - сторона экрана (0 слева, 1 сверху, 2 справа, 3 снизу). Только Windows 10.
            if (-not $w10) { return @() }
            $st = Get-LookReg $P.Stuck 'Settings' $null
            if (-not ($st -is [byte[]]) -or $st.Length -le 12) { throw 'нет данных о панели задач (StuckRects3)' }
            $nb = [byte[]]$st.Clone()
            $nb[12] = switch ($Value) { 'left' { 0 } 'top' { 1 } 'right' { 2 } default { 3 } }
            return @(@{ P = $P.Stuck; N = 'Settings'; V = $nb; T = 'Binary' })
        }
        'align' { if ($w10) { return @() }; return @(@{ P = $P.Adv; N = 'TaskbarAl'; V = $(if ($Value -eq 'left') { 0 } else { 1 }); T = 'DWord' }) }
        'search' { $v = switch ($Value) { 'hidden' { 0 } 'icon' { 1 } default { 2 } }; return @(@{ P = $P.Search; N = 'SearchboxTaskbarMode'; V = $v; T = 'DWord' }) }
        'taskview' { return @(@{ P = $P.Adv; N = 'ShowTaskViewButton'; V = (& $b $Value); T = 'DWord' }) }
        'widgets' {
            # Свежие сборки защищают TaskbarDa/ShellFeeds от записи - тогда работает политика.
            if ($w10) {
                if ($Value) { return @(@{ P = $P.PolFeeds; N = 'EnableFeeds'; Del = $true }, @{ P = $P.Feeds; N = 'ShellFeedsTaskbarViewMode'; V = 0; T = 'DWord'; Soft = $true }) }
                return @(@{ P = $P.Feeds; N = 'ShellFeedsTaskbarViewMode'; V = 2; T = 'DWord'; Soft = $true }, @{ P = $P.PolFeeds; N = 'EnableFeeds'; V = 0; T = 'DWord' })
            }
            if ($Value) { return @(@{ P = $P.PolDsh; N = 'AllowNewsAndInterests'; Del = $true }, @{ P = $P.Adv; N = 'TaskbarDa'; V = 1; T = 'DWord'; Soft = $true }) }
            return @(@{ P = $P.Adv; N = 'TaskbarDa'; V = 0; T = 'DWord'; Soft = $true }, @{ P = $P.PolDsh; N = 'AllowNewsAndInterests'; V = 0; T = 'DWord' })
        }
        'chat' {
            if ($w10) { return @(@{ P = $P.Adv; N = 'ShowCortanaButton'; V = (& $b $Value); T = 'DWord' }) }
            return @(@{ P = $P.Adv; N = 'ShowCopilotButton'; V = (& $b $Value); T = 'DWord' }, @{ P = $P.Adv; N = 'TaskbarMn'; V = (& $b $Value); T = 'DWord'; Soft = $true })
        }
        'small' { if (-not $w10) { return @() }; return @(@{ P = $P.Adv; N = 'TaskbarSmallIcons'; V = (& $b $Value); T = 'DWord' }) }
        'recommended' { return @(@{ P = $P.Adv; N = 'Start_TrackDocs'; V = (& $b $Value); T = 'DWord' }, @{ P = $P.Adv; N = 'Start_TrackProgs'; V = (& $b $Value); T = 'DWord' }) }
        'tips' {
            $ops = @(@{ P = $P.Cdm; N = 'SubscribedContent-338388Enabled'; V = (& $b $Value); T = 'DWord' }, @{ P = $P.Cdm; N = 'SystemPaneSuggestionsEnabled'; V = (& $b $Value); T = 'DWord'; Soft = $true })
            if (-not $w10) { $ops += @{ P = $P.Adv; N = 'Start_IrisRecommendations'; V = (& $b $Value); T = 'DWord'; Soft = $true } }
            return $ops
        }
        'seconds' { return @(@{ P = $P.Adv; N = 'ShowSecondsInSystemClock'; V = (& $b $Value); T = 'DWord' }) }
        'ext' { return @(@{ P = $P.Adv; N = 'HideFileExt'; V = $(if ($Value) { 0 } else { 1 }); T = 'DWord' }) }
        'hidden' { return @(@{ P = $P.Adv; N = 'Hidden'; V = $(if ($Value) { 1 } else { 2 }); T = 'DWord' }) }
        'openTo' { return @(@{ P = $P.Adv; N = 'LaunchTo'; V = $(if ($Value -eq 'pc') { 1 } else { 2 }); T = 'DWord' }) }
        'ctx' { if ($w10) { return @() }; return @(@{ Ctx = $(if ($Value -eq 'classic') { 'on' } else { 'off' }) }) }
    }
    return @()
}

function Initialize-LookNative {
    if ('PotatoPC.LookNative' -as [type]) { return }
    Add-Type -Namespace 'PotatoPC' -Name 'LookNative' -MemberDefinition @'
[DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)] public static extern bool SystemParametersInfo(uint a, uint p, string v, uint f);
[DllImport("user32.dll", EntryPoint = "SystemParametersInfoW", SetLastError = true)] public static extern bool SystemParametersInfoPtr(uint a, uint p, System.IntPtr v, uint f);
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern System.IntPtr SendMessageTimeout(System.IntPtr h, uint m, System.UIntPtr w, string l, uint f, uint t, out System.UIntPtr r);
[DllImport("user32.dll")] public static extern bool SetSysColors(int c, int[] e, int[] v);
'@
}

function Update-LookShell {
    # Фон. Сообщить Windows о новых настройках и перезапустить Проводник.
    param([string[]]$Keys = @(), [string]$Wallpaper = $null, [bool]$Anim = $true, [switch]$NoExplorer)
    try { Initialize-LookNative } catch { Write-Log ('Внешний вид: ' + $_.Exception.Message) 'warn' }
    try {
        if ($Keys -contains 'wp') {
            if (-not $Wallpaper) { [void][PotatoPC.LookNative]::SetSysColors(1, @(1), @(0x734F2D)) }
            [void][PotatoPC.LookNative]::SystemParametersInfo(0x14, 0, [string]$Wallpaper, 3)
        }
        if ($Keys -contains 'anim') {
            $mem = [System.Runtime.InteropServices.Marshal]::AllocHGlobal(8)
            try {
                [System.Runtime.InteropServices.Marshal]::WriteInt32($mem, 0, 8)
                [System.Runtime.InteropServices.Marshal]::WriteInt32($mem, 4, $(if ($Anim) { 1 } else { 0 }))
                [void][PotatoPC.LookNative]::SystemParametersInfoPtr(0x49, 8, $mem, 3)
            } finally { [System.Runtime.InteropServices.Marshal]::FreeHGlobal($mem) }
            [void][PotatoPC.LookNative]::SystemParametersInfoPtr(0x1043, 0, [System.IntPtr]$(if ($Anim) { 1 } else { 0 }), 3)
        }
        $r = [System.UIntPtr]::Zero
        foreach ($msg in @('ImmersiveColorSet', 'WindowsThemeElement', 'TraySettings')) {
            [void][PotatoPC.LookNative]::SendMessageTimeout([System.IntPtr]0xFFFF, 0x1A, [System.UIntPtr]::Zero, $msg, 2, 2000, [ref]$r)
        }
    } catch { Write-Log ('Внешний вид: Windows не приняла часть настроек сразу - они применятся после перезахода. ' + $_.Exception.Message) 'warn' }
    $needExplorer = @($Keys | Where-Object { $_ -notin @('wp', 'anim') }).Count -gt 0
    if ($needExplorer -and -not $NoExplorer) {
        Write-Log 'Перезапуск Проводника…'
        Get-Process -Name explorer -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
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

function Invoke-LookOp {
    param($Op)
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
        if (Test-Path -LiteralPath $Op.P) { Remove-ItemProperty -LiteralPath $Op.P -Name $Op.N -Force -ErrorAction SilentlyContinue }
        return
    }
    if (-not (Test-Path -LiteralPath $Op.P)) { New-Item -Path $Op.P -Force -ErrorAction Stop | Out-Null }
    $val = $Op.V
    if ($Op.T -eq 'Binary') { $val = [byte[]]@($Op.V) }
    New-ItemProperty -LiteralPath $Op.P -Name $Op.N -Value $val -PropertyType $Op.T -Force -ErrorAction Stop | Out-Null
}

function Invoke-LookApply {
    # Фон. $Changes: ключ -> новое значение. Возвращает @{ Ok; Fail; Snapshot }.
    param([hashtable]$Changes, [int]$Os = 11, [string]$WpPath = '')
    $lbl = Get-LookLabels
    $all = @()
    $byKey = @{}
    $okKeys = @(); $fail = @()
    foreach ($k in @($Changes.Keys)) {
        try { $ops = @(Get-LookOps -Key $k -Value $Changes[$k] -Os $Os -WpPath $WpPath); $byKey[$k] = $ops; $all += $ops }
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
    $wall = $null
    if ($okKeys -contains 'wp') { $wall = [string](Get-LookReg (Get-LookPaths).Desk 'Wallpaper' '') }
    Update-LookShell -Keys $okKeys -Wallpaper $wall -Anim ([bool]$Changes['anim'])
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
    $P = Get-LookPaths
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
            } elseif (Test-Path -LiteralPath $r.P) {
                Remove-ItemProperty -LiteralPath $r.P -Name $r.N -Force -ErrorAction SilentlyContinue
            }
        } catch { $bad++; Write-Log ('Откат: ' + $r.P + ' ' + $r.N + ' - ' + $_.Exception.Message) 'warn' }
    }
    $wall = [string](Get-LookReg $P.Desk 'Wallpaper' '')
    Update-LookShell -Keys @('wp', 'anim', 'taskbar') -Wallpaper $wall -Anim ([string](Get-LookReg $P.Metr 'MinAnimate' '1') -ne '0')
    if ($bad -eq 0) { Write-Log 'Внешний вид возвращён как было' 'ok' }
    Add-History -Kind 'look' -Name 'Откат внешнего вида' -Result $(if ($bad) { 'err' } else { 'ok' })
    return ($bad -eq 0)
}

# --- Страница ---

function Build-Page_look {
    $ui = @{ Os = [int]$WinInfo.Major; Build = [int]$WinInfo.Build; Sel = 'taskbar'; Busy = $false }
    $ui.Reset = New-Button -Text 'Сбросить' -OnClick { Reset-LookDraft }
    $ui.Apply = New-Button -Text 'Применить' -Icon 'check' -Kind Primary -OnClick { Invoke-LookApplyUi }
    $bar = New-ActionBar -Right @($ui.Reset, $ui.Apply)
    $ui.Bar = $bar
    $osText = New-Text -Text ('Определено: ' + $WinInfo.Name) -Size 12 -Color 'Muted'
    $L = New-PageLayout -Title 'Внешний вид' -Subtitle 'Нажмите на любой элемент рабочего стола - справа появятся его настройки. На ПК ничего не меняется, пока не нажмёте «Применить».' -HeaderRight @($osText) -ActionBar $bar.Root

    $ui.Presets = New-Object System.Windows.Controls.Primitives.UniformGrid
    $ui.Presets.Columns = 4
    $ui.Presets.Margin = New-Thickness 0, 0, -12, 16
    [void]$L.Body.Children.Add($ui.Presets)

    $g = New-Object System.Windows.Controls.Grid
    [void]$g.ColumnDefinitions.Add((New-Object System.Windows.Controls.ColumnDefinition))
    $c2 = New-Object System.Windows.Controls.ColumnDefinition; $c2.Width = 320; [void]$g.ColumnDefinitions.Add($c2)
    $left = New-Stack -Margin (0, 0, 16, 0)
    $vb = New-Object System.Windows.Controls.Viewbox
    $vb.Stretch = 'Uniform'; $vb.StretchDirection = 'Both'; $vb.HorizontalAlignment = 'Stretch'
    $ui.PreviewHost = New-Object System.Windows.Controls.Border
    $vb.Child = $ui.PreviewHost
    [void]$left.Children.Add($vb)
    $ui.Chips = New-Object System.Windows.Controls.WrapPanel
    $ui.Chips.Margin = New-Thickness 0, 10, 0, 0
    [void]$left.Children.Add($ui.Chips)
    [void]$g.Children.Add($left)
    $ui.Panel = New-Stack
    $pc = New-Card -Child $ui.Panel -Padding 18 -Background 'Panel'
    $pc.VerticalAlignment = 'Top'
    [System.Windows.Controls.Grid]::SetColumn($pc, 1)
    [void]$g.Children.Add($pc)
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

function Select-LookZone {
    param([string]$Zone)
    $script:LkUi.Sel = $Zone
    Update-LookView
}

function Reset-LookDraft {
    $ui = $script:LkUi
    $ui.S = $ui.Cur.Clone()
    Update-LookView
}

function Get-LookChanges {
    $ui = $script:LkUi
    $ch = @{}
    foreach ($k in (Get-LookKeys)) {
        if ($ui.Os -eq 10 -and $k -in @('align', 'ctx')) { continue }
        if ($ui.Os -ne 10 -and $k -in @('small', 'pos')) { continue }
        if ($ui.S[$k] -ne $ui.Cur[$k]) { $ch[$k] = $ui.S[$k] }
    }
    return $ch
}

function Invoke-LookApplyUi {
    $ui = $script:LkUi
    if ($ui.Busy) { return }
    $ch = Get-LookChanges
    if ($ch.Count -eq 0) { return }
    $lbl = Get-LookLabels
    $list = (@($ch.Keys | ForEach-Object { '  • ' + $lbl[$_] }) -join "`n")
    if (-not (Show-Confirm -Message ("Применить изменения?`n`n" + $list + "`n`nПроводник перезапустится - панель задач на секунду пропадёт. Старые значения сохранятся для отката.") -Title 'Внешний вид')) { return }
    $ui.Busy = $true
    $ui.Apply.IsEnabled = $false; $ui.Reset.IsEnabled = $false
    $ui.Bar.Text.Text = 'Применяю…'
    Start-BgTask -Name 'Внешний вид' -Vars @{ Ch = $ch; Os = $ui.Os; Wp = [string]$ui.Cur.wpPath } -Script {
        Invoke-LookApply -Changes $Ch -Os $Os -WpPath $Wp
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
    } | Out-Null
}

# --- Отрисовка ---

function Get-LookPal {
    param([bool]$Dark, [bool]$Transp)
    if ($Dark) {
        return @{ Win = $(if ($Transp) { '#E6202020' } else { '#202020' }); Fg = '#EDEDED'; Sub = '#9A9A9A'; Bar = '#2B2B2B'; Side = '#272727'; Tb = $(if ($Transp) { '#C21C1C1C' } else { '#1C1C1C' }); Box = '#2B2B2B'; BoxLine = '#3A3A3A'; Hover = '#22FFFFFF' }
    }
    return @{ Win = $(if ($Transp) { '#E6F9F9F9' } else { '#F9F9F9' }); Fg = '#1B1B1B'; Sub = '#666666'; Bar = '#EEF0F3'; Side = '#F1F3F6'; Tb = $(if ($Transp) { '#C7EEF0F4' } else { '#E9ECF0' }); Box = '#FFFFFF'; BoxLine = '#D6D9DE'; Hover = '#18000000' }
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
    $t = New-Text -Text $Text -Size $Size -Color $Color -Weight $Weight
    return $t
}

function Add-LkClick {
    # Клик по элементу примера выбирает его зону. Tag = зона.
    param($El, [string]$Zone)
    $El.Tag = $Zone
    $El.Cursor = [System.Windows.Input.Cursors]::Hand
    if ($null -eq $El.Background) { $El.Background = [System.Windows.Media.Brushes]::Transparent }
    $El.Add_MouseLeftButtonUp({ param($s, $e) $e.Handled = $true; Select-LookZone ([string]$this.Tag) })
}

function New-LkZone {
    # Рамка вокруг зоны: жёлтая у выбранной, пунктир при наведении.
    param($Child, [string]$Zone, [double]$R = 6, $X = $null, $Y = $null)
    $b = New-Object System.Windows.Controls.Border
    $b.BorderThickness = New-Thickness 2
    $b.CornerRadius = New-Object System.Windows.CornerRadius ($R + 2)
    $sel = ($script:LkUi.Sel -eq $Zone)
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
    param($Content, [string]$Fg, [double]$H = 36, [double]$MinW = 36, [double]$R = 6)
    $b = New-LkBox -H $H -R $R -Child $Content
    $b.MinWidth = $MinW; $b.Padding = New-Thickness 6, 0, 6, 0; $b.Margin = New-Thickness 1, 0, 1, 0
    $b.VerticalAlignment = 'Center'
    if ($Content -is [System.Windows.FrameworkElement]) { $Content.HorizontalAlignment = 'Center'; $Content.VerticalAlignment = 'Center' }
    Add-LkClick $b 'taskbar'
    return $b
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
    $pal = Get-LookPal -Dark ($s.theme -eq 'dark') -Transp ([bool]$s.transp)
    $acc = [string]$s.accent
    $W = 800; $H = 452
    $tbH = if ($w10) { if ($s.small) { 32 } else { 40 } } else { 44 }
    # Сторона экрана (только Windows 10). Для боковой панели $vW - её ширина; $ox/$oy/$rx - сдвиг содержимого стола.
    $pos = if ($w10) { [string]$s.pos } else { 'bottom' }
    $vert = ($pos -eq 'left' -or $pos -eq 'right')
    $vW = if ($s.small) { 48 } else { 62 }
    $ox = if ($pos -eq 'left') { $vW } else { 0 }
    $oy = if ($pos -eq 'top') { $tbH } else { 0 }
    $rx = if ($pos -eq 'right') { $vW } else { 0 }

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
        $lg = New-Object System.Windows.Media.LinearGradientBrush ([System.Windows.Media.ColorConverter]::ConvertFromString('#1C2A55')), ([System.Windows.Media.ColorConverter]::ConvertFromString('#0F1630')), 70
        $gr.Background = $lg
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
    if ($ui.Sel -eq 'desktop') {
        $fr = New-LkBox -W $W -H $H -X 0 -Y 0
        $fr.BorderBrush = Get-Brush 'Accent'; $fr.BorderThickness = New-Thickness 3; $fr.IsHitTestVisible = $false
        [void]$cv.Children.Add($fr)
    }

    # значки рабочего стола
    $icons = New-Stack
    $defs = @(@('pc', 'Этот компьютер', '#3B82F6'), @('bin', 'Корзина', '#64748B'), @('user', 'Пользователь', '#F59E0B'), @('net', 'Сеть', '#10B981'), @('cp', 'Панель управления', '#8B5CF6'))
    foreach ($d in $defs) {
        if (-not $s[$d[0]]) { continue }
        $sp = New-Stack
        $sq = New-LkBox -W 34 -H 34 -Bg $d[2] -R 7
        $inner = New-LkBox -W 16 -H 12 -R 3; $inner.BorderBrush = Get-Brush '#E6FFFFFF'; $inner.BorderThickness = New-Thickness 2
        $sq.Child = $inner
        [void]$sp.Children.Add($sq)
        $t = New-LkText -Text $d[1] -Size 11
        $t.TextTrimming = 'None'; $t.TextWrapping = 'Wrap'
        $t.HorizontalAlignment = 'Center'; $t.TextAlignment = 'Center'; $t.Margin = New-Thickness 0, 4, 0, 0
        $t.Effect = New-Object System.Windows.Media.Effects.DropShadowEffect -Property @{ BlurRadius = 3; ShadowDepth = 1; Opacity = 0.8 }
        [void]$sp.Children.Add($t)
        $cell = New-LkBox -W 76 -Child $sp; $cell.Padding = New-Thickness 2, 6, 2, 6
        [void]$icons.Children.Add($cell)
    }
    if ($icons.Children.Count) { [void]$cv.Children.Add((New-LkZone -Child $icons -Zone 'icons' -X (10 + $ox) -Y (10 + $oy))) }

    # окно Проводника
    $homeName = if ($w10) { 'Быстрый доступ' } else { 'Главная' }
    $win = New-LkBox -W 380 -H 236 -Bg $pal.Win -R 9
    $win.Effect = New-Object System.Windows.Media.Effects.DropShadowEffect -Property @{ BlurRadius = 24; ShadowDepth = 6; Opacity = 0.45 }
    $wd = New-Object System.Windows.Controls.DockPanel
    $title = New-LkBox -H 30 -Bg $pal.Bar
    $title.CornerRadius = New-Object System.Windows.CornerRadius 9, 9, 0, 0
    $title.Padding = New-Thickness 10, 0, 10, 0
    $tdp = New-Object System.Windows.Controls.DockPanel
    $tr = New-LkText -Text '—   ▢   ✕' -Size 11 -Color $pal.Sub; [System.Windows.Controls.DockPanel]::SetDock($tr, 'Right'); [void]$tdp.Children.Add($tr)
    [void]$tdp.Children.Add((New-LkText -Text $(if ($s.openTo -eq 'pc') { 'Этот компьютер' } else { $homeName }) -Size 12 -Color $pal.Fg))
    $title.Child = $tdp
    [System.Windows.Controls.DockPanel]::SetDock($title, 'Top'); [void]$wd.Children.Add($title)
    $side = New-Stack; $side.Width = 104
    $sideB = New-LkBox -Bg $pal.Side -Child $side; $sideB.Padding = New-Thickness 8
    $sideB.CornerRadius = New-Object System.Windows.CornerRadius 0, 0, 0, 9
    foreach ($x in @(@($homeName, $pal.Fg), @('Этот компьютер', $pal.Fg), @('Загрузки', $pal.Sub), @('Документы', $pal.Sub))) { $t = New-LkText -Text $x[0] -Size 11 -Color $x[1]; $t.Margin = New-Thickness 0, 0, 0, 7; [void]$side.Children.Add($t) }
    [System.Windows.Controls.DockPanel]::SetDock($sideB, 'Left'); [void]$wd.Children.Add($sideB)
    $files = New-Stack -Margin (6, 6, 6, 6)
    $fdefs = @(@('Отчёт', '.docx', 'Документ', '#2F6FDE', $false), @('Фото_отпуск', '.jpg', 'Рисунок', '#E0884A', $false), @('setup', '.exe', 'Приложение', '#7A8494', $false), @('desktop', '.ini', 'Системный', '#9AA3B2', $true))
    $i = 0
    foreach ($f in $fdefs) {
        if ($f[4] -and -not $s.hidden) { continue }
        $row = New-LkBox -H 28 -R 5 -Bg $(if ($i -eq 0) { '#33' + $acc.TrimStart('#') } else { '#00000000' })
        $row.Padding = New-Thickness 8, 0, 8, 0
        if ($f[4]) { $row.Opacity = 0.55 }
        $rd = New-Object System.Windows.Controls.DockPanel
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

    # меню правой кнопки
    if ($ui.Sel -eq 'context') {
        $cm = New-Stack
        $cmb = New-LkBox -W 210 -Bg $(if ($s.theme -eq 'dark') { '#2B2B2B' } else { '#F9F9F9' }) -R 8 -X (580 - $rx) -Y (30 + $oy) -Child $cm
        $cmb.Padding = New-Thickness 5
        $cmb.Effect = New-Object System.Windows.Media.Effects.DropShadowEffect -Property @{ BlurRadius = 20; ShadowDepth = 4; Opacity = 0.45 }
        if ($s.ctx -eq 'new' -and -not $w10) {
            $top = New-Stack -Orientation Horizontal -Margin (6, 4, 6, 6)
            for ($q = 0; $q -lt 4; $q++) { $bx = New-LkBox -W 26 -H 22 -R 4 -Bg '#33808080'; $bx.Margin = New-Thickness 0, 0, 4, 0; [void]$top.Children.Add($bx) }
            [void]$cm.Children.Add($top)
            $items = @(@('Вид', '›'), @('Сортировка', '›'), @('Создать', '›'), @('Параметры экрана', ''), @('Персонализация', ''), $null, @('Показать дополнительные параметры', '', 1))
        } else {
            $items = @(@('Вид', '›'), @('Сортировка', '›'), @('Обновить', ''), $null, @('Вставить', ''), @('Создать', '›'), $null, @('Параметры экрана', ''), @('Персонализация', ''), @('Открыть в Терминале', ''))
        }
        foreach ($it in $items) {
            if ($null -eq $it) { $sep = New-LkBox -H 1 -Bg '#4D808080'; $sep.Margin = New-Thickness 6, 4, 6, 4; [void]$cm.Children.Add($sep); continue }
            $r = New-Object System.Windows.Controls.DockPanel; $r.Height = 26; $r.Margin = New-Thickness 10, 0, 10, 0
            $ar = New-LkText -Text $it[1] -Size 12 -Color $pal.Fg; [System.Windows.Controls.DockPanel]::SetDock($ar, 'Right'); [void]$r.Children.Add($ar)
            $tx = New-LkText -Text $it[0] -Size 12 -Color $pal.Fg; if ($it.Count -gt 2) { $tx.Opacity = 0.6 }
            [void]$r.Children.Add($tx)
            [void]$cm.Children.Add($r)
        }
        [void]$cv.Children.Add($cmb)
    }

    # меню Пуск
    if ($ui.Sel -eq 'start') {
        if ($w10) {
            $st = New-Object System.Windows.Controls.DockPanel
            $sx = switch ($pos) { 'left' { $vW } 'right' { $W - $vW - 420 } default { 0 } }
            $sy = switch ($pos) { 'top' { $tbH } 'bottom' { $H - $tbH - 300 } default { $H - 300 } }
            $stb = New-LkBox -W 420 -H 300 -Bg $pal.Win -X $sx -Y $sy -Child $st
            $l = New-Stack; $lb = New-LkBox -W 170 -Bg $pal.Side -Child $l; $lb.Padding = New-Thickness 12
            $rows = @()
            if ($s.recommended) { $rows += @(@('Часто используемые', 1), @('Браузер', 0), @('Word', 0), @('Калькулятор', 0)) }
            $rows += @(@('А', 1), @('Будильники и часы', 0), @('П', 1), @('Параметры', 0), @('Почта', 0))
            foreach ($x in $rows) { $t = New-LkText -Text $x[0] -Size 11 -Color $pal.Fg -Weight $(if ($x[1]) { 'SemiBold' } else { 'Normal' }); $t.Margin = New-Thickness 0, 0, 0, 8; [void]$l.Children.Add($t) }
            [System.Windows.Controls.DockPanel]::SetDock($lb, 'Left'); [void]$st.Children.Add($lb)
            $tiles = New-Object System.Windows.Controls.WrapPanel; $tiles.Margin = New-Thickness 10
            foreach ($c in @($acc, '#2F8FDE', '#2E9E5B', '#5B5FC7', '#7A8494')) { $tl = New-LkBox -W 72 -H 64 -Bg $c -R 2; $tl.Margin = New-Thickness 0, 0, 4, 4; [void]$tiles.Children.Add($tl) }
            if ($s.tips) {
                $ad = New-LkBox -W 72 -H 64 -R 2 -Child (New-Object System.Windows.Controls.TextBlock -Property @{ Text = 'Реклама: игры и приложения'; FontSize = 10; Foreground = (Get-Brush '#E06C6C'); TextWrapping = 'Wrap' })
                $ad.BorderBrush = Get-Brush '#E06C6C'; $ad.BorderThickness = New-Thickness 1; $ad.Padding = New-Thickness 5; $ad.Margin = New-Thickness 0, 0, 4, 4
                [void]$tiles.Children.Add($ad)
            }
            [void]$st.Children.Add($tiles)
            [void]$cv.Children.Add($stb)
        } else {
            $st = New-Stack
            $sx = if ($s.align -eq 'center') { ($W - 350) / 2 } else { 8 }
            $stb = New-LkBox -W 350 -Bg $pal.Win -R 9 -X $sx -Y 0 -Child $st
            $stb.Padding = New-Thickness 14
            $stb.Effect = New-Object System.Windows.Media.Effects.DropShadowEffect -Property @{ BlurRadius = 24; ShadowDepth = 6; Opacity = 0.45 }
            $sb = New-LkBox -H 30 -R 15 -Bg $pal.Side -Child (New-LkText -Text 'Поиск приложений и файлов' -Size 12 -Color $pal.Sub); $sb.Padding = New-Thickness 12, 0, 12, 0
            [void]$st.Children.Add($sb)
            [void]$st.Children.Add((New-LkText -Text 'Закреплено' -Size 12 -Color $pal.Fg -Weight 'SemiBold')); $st.Children[1].Margin = New-Thickness 0, 10, 0, 8
            $pg = New-Object System.Windows.Controls.Primitives.UniformGrid; $pg.Columns = 6
            foreach ($p in @(@('Браузер', '#2F8FDE'), @('Почта', '#3B6FD8'), @('Фото', '#2E9E5B'), @('Магазин', '#5B5FC7'), @('Параметры', '#7A8494'), @('Калькулятор', '#4A5262'))) {
                $ps = New-Stack; $sq = New-LkBox -W 30 -H 30 -R 7 -Bg $p[1]; [void]$ps.Children.Add($sq)
                $t = New-LkText -Text $p[0] -Size 9 -Color $pal.Sub; $t.HorizontalAlignment = 'Center'; $t.Margin = New-Thickness 0, 4, 0, 0; [void]$ps.Children.Add($t)
                [void]$pg.Children.Add($ps)
            }
            [void]$st.Children.Add($pg)
            if ($s.tips) {
                $ad = New-LkBox -R 7 -Child (New-LkText -Text 'Реклама: «Попробуйте новую игру из Store»' -Size 11 -Color '#E06C6C')
                $ad.BorderBrush = Get-Brush '#E06C6C'; $ad.BorderThickness = New-Thickness 1; $ad.Padding = New-Thickness 10, 7, 10, 7; $ad.Margin = New-Thickness 0, 10, 0, 0
                [void]$st.Children.Add($ad)
            }
            if ($s.recommended) {
                $t = New-LkText -Text 'Рекомендуемое' -Size 12 -Color $pal.Fg -Weight 'SemiBold'; $t.Margin = New-Thickness 0, 12, 0, 6; [void]$st.Children.Add($t)
                foreach ($x in @(@('Отчёт - открыт вчера', '#2F6FDE'), @('Таблица расходов - 2 дня назад', '#2E9E5B'))) {
                    $r = New-Stack -Orientation Horizontal -Margin (0, 0, 0, 6)
                    [void]$r.Children.Add((New-LkBox -W 22 -H 22 -R 5 -Bg $x[1]))
                    $tt = New-LkText -Text $x[0] -Size 11 -Color $pal.Fg; $tt.Margin = New-Thickness 8, 0, 0, 0; [void]$r.Children.Add($tt)
                    [void]$st.Children.Add($r)
                }
            }
            $stb.Measure((New-Object System.Windows.Size 350, 1000))
            [System.Windows.Controls.Canvas]::SetTop($stb, $H - $tbH - 8 - $stb.DesiredSize.Height)
            [void]$cv.Children.Add($stb)
        }
    }

    # панель задач
    if ($vert) { $tb = New-LkBox -W $vW -H $H -Bg $pal.Tb -X $(if ($pos -eq 'left') { 0 } else { $W - $vW }) -Y 0 }
    else { $tb = New-LkBox -W $W -H $tbH -Bg $pal.Tb -X 0 -Y $(if ($pos -eq 'top') { 0 } else { $H - $tbH }) }
    Add-LkClick $tb 'taskbar'
    if ($ui.Sel -eq 'taskbar') { $tb.BorderBrush = Get-Brush 'Accent'; $tb.BorderThickness = New-Thickness 2 }
    $dp = New-Object System.Windows.Controls.DockPanel
    $dp.Margin = if ($vert) { New-Thickness 0, 0, 0, 6 } else { New-Thickness $(if ($w10) { 0 } else { 8 }), 0, 8, 0 }
    $iH = if ($vert) { 40 } elseif ($w10) { $tbH } else { 36 }; $iR = if ($w10) { 0 } else { 6 }
    $iW = if ($vert) { $vW } elseif ($w10) { if ($s.small) { 34 } else { 46 } } else { 36 }
    # трей и часы
    $tray = New-Stack -Orientation $(if ($vert) { 'Vertical' } else { 'Horizontal' })
    $tray.VerticalAlignment = 'Center'
    if ($vert) { $tray.HorizontalAlignment = 'Center' }
    $t1 = New-LkText -Text 'РУС' -Size 11 -Color $pal.Fg; $t1.Margin = New-Thickness 6, 0, 6, 0; $t1.Opacity = 0.8; [void]$tray.Children.Add($t1)
    $t2 = New-LkText -Text 'Wi-Fi · Звук' -Size 11 -Color $pal.Fg; $t2.Margin = New-Thickness 4, 0, 6, 0; $t2.Opacity = 0.8; [void]$tray.Children.Add($t2)
    $clk = New-Stack
    $ct = New-LkText -Text $(if ($s.seconds) { '14:32:07' } else { '14:32' }) -Size 11 -Color $pal.Fg; $ct.HorizontalAlignment = 'Right'; [void]$clk.Children.Add($ct)
    if (-not ($w10 -and $s.small)) { $cd = New-LkText -Text $(if ($vert) { '30.11' } else { '30.11.2026' }) -Size 11 -Color $pal.Fg; $cd.HorizontalAlignment = 'Right'; [void]$clk.Children.Add($cd) }
    $clkB = New-LkBox -Child $clk; $clkB.Padding = New-Thickness 6, 0, 6, 0; $clkB.VerticalAlignment = 'Center'
    [void]$tray.Children.Add((New-LkZone -Child $clkB -Zone 'clock' -R 4))
    if ($vert) { $t2.Text = 'Wi-Fi'; foreach ($x in @($t1, $t2)) { $x.HorizontalAlignment = 'Center'; $x.Margin = New-Thickness 0, 0, 0, 6 } }
    [System.Windows.Controls.DockPanel]::SetDock($tray, $(if ($vert) { 'Bottom' } else { 'Right' })); [void]$dp.Children.Add($tray)
    $weather = {
        param($long)
        $sp = New-Stack -Orientation Horizontal
        [void]$sp.Children.Add((New-LkBox -W 16 -H 16 -R 8 -Bg '#F2B33D'))
        $t = New-LkText -Text $(if ($long) { '8° Облачно' } else { '8°' }) -Size 11 -Color $pal.Fg; $t.Margin = New-Thickness 6, 0, 0, 0; [void]$sp.Children.Add($t)
        New-LkTbItem -Content $sp -Fg $pal.Fg -H $iH -MinW $iW -R $iR
    }
    if ($s.widgets -and -not $w10 -and $s.align -eq 'center') { $wl = & $weather $true; [System.Windows.Controls.DockPanel]::SetDock($wl, 'Left'); [void]$dp.Children.Add($wl) }
    $grp = New-Stack -Orientation $(if ($vert) { 'Vertical' } else { 'Horizontal' })
    $grp.HorizontalAlignment = if ($vert) { 'Center' } elseif ($s.align -eq 'center' -and -not $w10) { 'Center' } else { 'Left' }
    $grp.VerticalAlignment = if ($vert) { 'Top' } else { 'Center' }
    $startBox = New-LkBox -H $iH -R $iR -Child (New-LkWinLogo -Color $(if ($w10) { $pal.Fg } else { $acc }) -Size $(if ($w10 -and $s.small) { 14 } else { 18 }))
    $startBox.MinWidth = $iW; $startBox.Padding = New-Thickness 6, 0, 6, 0; $startBox.Child.HorizontalAlignment = 'Center'; $startBox.Child.VerticalAlignment = 'Center'
    [void]$grp.Children.Add((New-LkZone -Child $startBox -Zone 'start' -R $iR))
    $mag = { $p = New-Object System.Windows.Shapes.Path; $p.Data = [System.Windows.Media.Geometry]::Parse('M7,2.5 A4.5,4.5 0 1 1 7,11.5 A4.5,4.5 0 1 1 7,2.5 M10.5,10.5 L14,14'); $p.Stroke = Get-Brush $pal.Fg; $p.StrokeThickness = 1.6; $p.Width = 16; $p.Height = 16; $p }
    # На боковой панели Windows показывает поиск значком, даже если выбрано поле.
    if ($s.search -eq 'icon' -or ($vert -and $s.search -eq 'box')) { [void]$grp.Children.Add((New-LkTbItem -Content (& $mag) -Fg $pal.Fg -H $iH -MinW $iW -R $iR)) }
    elseif ($s.search -eq 'box') {
        $sp = New-Stack -Orientation Horizontal
        [void]$sp.Children.Add((& $mag))
        $t = New-LkText -Text $(if ($w10) { 'Введите здесь текст для поиска' } else { 'Поиск' }) -Size 11 -Color $pal.Sub; $t.Margin = New-Thickness 8, 0, 0, 0; [void]$sp.Children.Add($t)
        $sb = New-LkBox -W $(if ($w10) { if ($s.small) { 200 } else { 240 } } else { 160 }) -H $(if ($w10) { $tbH } else { 30 }) -R $(if ($w10) { 0 } else { 15 }) -Bg $pal.Box -Child $sp
        $sp.VerticalAlignment = 'Center'; $sb.Padding = New-Thickness 12, 0, 12, 0; $sb.Margin = New-Thickness 2, 0, 2, 0
        if (-not $w10) { $sb.BorderBrush = Get-Brush $pal.BoxLine; $sb.BorderThickness = New-Thickness 1 }
        Add-LkClick $sb 'taskbar'
        [void]$grp.Children.Add($sb)
    }
    if ($s.taskview) {
        $tv = New-Object System.Windows.Controls.Canvas; $tv.Width = 18; $tv.Height = 16
        foreach ($rr in @(@(1, 3), @(7, 1))) { $r = New-Object System.Windows.Shapes.Rectangle; $r.Width = 10; $r.Height = 10; $r.RadiusX = 2; $r.RadiusY = 2; $r.Stroke = Get-Brush $pal.Fg; $r.StrokeThickness = 1.4; [System.Windows.Controls.Canvas]::SetLeft($r, $rr[0]); [System.Windows.Controls.Canvas]::SetTop($r, $rr[1]); [void]$tv.Children.Add($r) }
        [void]$grp.Children.Add((New-LkTbItem -Content $tv -Fg $pal.Fg -H $iH -MinW $iW -R $iR))
    }
    if ($s.chat) {
        if ($w10) { $ch = New-LkBox -W 14 -H 14 -R 7; $ch.BorderBrush = Get-Brush $pal.Fg; $ch.BorderThickness = New-Thickness 2 }
        else { $ch = New-LkBox -W 18 -H 18 -R 6 -Bg '#8E6BF0' }
        [void]$grp.Children.Add((New-LkTbItem -Content $ch -Fg $pal.Fg -H $iH -MinW $iW -R $iR))
    }
    $pi = 0
    foreach ($p in @('#F2B33D', '#2F8FDE', '#3B6FD8', '#5B5FC7')) {
        $sp = New-Object System.Windows.Controls.Grid
        $sz = if ($w10 -and $s.small) { 16 } else { 20 }
        $sq = New-LkBox -W $sz -H $sz -R $(if ($w10) { 2 } else { 5 }) -Bg $p
        [void]$sp.Children.Add($sq)
        $ul = New-LkBox -W $(if ($pi -eq 0) { if ($w10) { $iW - 4 } else { 14 } } else { if ($w10) { 0 } else { 5 } }) -H $(if ($w10) { 2 } else { 3 }) -R 1 -Bg $acc
        $ul.VerticalAlignment = 'Bottom'; $ul.Margin = New-Thickness 0, 0, 0, $(if ($w10) { 0 } else { -9 })
        $sp.Height = $iH; $sq.VerticalAlignment = 'Center'
        [void]$sp.Children.Add($ul)
        [void]$grp.Children.Add((New-LkTbItem -Content $sp -Fg $pal.Fg -H $iH -MinW $iW -R $iR))
        $pi++
    }
    if ($s.widgets -and ($w10 -or $s.align -eq 'left')) { [void]$grp.Children.Add((& $weather $w10)) }
    $hold = New-Object System.Windows.Controls.Grid
    [void]$hold.Children.Add($grp)
    [void]$dp.Children.Add($hold)
    $tb.Child = $dp
    [void]$cv.Children.Add($tb)

    $outer = New-LkBox -W $W -H $H -R 10 -Child $cv
    $outer.ClipToBounds = $true
    $clip = New-Object System.Windows.Media.RectangleGeometry (New-Object System.Windows.Rect 0, 0, $W, $H), 10, 10
    $cv.Clip = $clip
    return $outer
}

function New-LookOption {
    param($Opt)
    $ui = $script:LkUi
    $sp = New-Stack -Margin (0, 0, 0, 16)
    $head = New-Object System.Windows.Controls.DockPanel
    $changed = ($Opt.Key -and ($ui.S[$Opt.Key] -ne $ui.Cur[$Opt.Key]))
    if ($Opt.Kind -eq 'tog') {
        $tg = New-Toggle -Checked ([bool]$ui.S[$Opt.Key]) -Tag $Opt.Key -OnClick { Set-LookValue -Key ([string]$this.Tag) -Value ([bool]$this.IsChecked) }
        [System.Windows.Controls.DockPanel]::SetDock($tg, 'Right'); [void]$head.Children.Add($tg)
    }
    $ls = New-Stack -Orientation Horizontal
    [void]$ls.Children.Add((New-Text -Text $Opt.Label -Size 13 -Weight 'SemiBold'))
    if ($changed) {
        $dot = New-Object System.Windows.Shapes.Ellipse
        $dot.Width = 7; $dot.Height = 7; $dot.Fill = Get-Brush 'Accent'; $dot.Margin = New-Thickness 7, 0, 0, 0; $dot.VerticalAlignment = 'Center'
        $dot.ToolTip = 'Изменено - ещё не применено'
        [void]$ls.Children.Add($dot)
    }
    [void]$head.Children.Add($ls)
    [void]$sp.Children.Add($head)
    if ($Opt.Kind -eq 'seg') {
        $wp = New-Object System.Windows.Controls.WrapPanel
        $wp.Margin = New-Thickness 0, 8, 0, 0
        foreach ($c in $Opt.Choices) {
            $b = New-Button -Text $c[1] -Kind Chip -Tag @($Opt.Key, $c[0]) -OnClick { Set-LookValue -Key ([string]$this.Tag[0]) -Value ([string]$this.Tag[1]) }
            $b.Margin = New-Thickness 0, 0, 6, 6
            Set-ChipActive -Button $b -Active ([string]$ui.S[$Opt.Key] -eq [string]$c[0])
            [void]$wp.Children.Add($b)
        }
        [void]$sp.Children.Add($wp)
    }
    if ($Opt.Kind -eq 'color') {
        $wp = New-Object System.Windows.Controls.WrapPanel
        $wp.Margin = New-Thickness 0, 8, 0, 0
        $list = @(Get-LookAccents)
        if ($list -notcontains [string]$ui.Cur.accent) { $list = @([string]$ui.Cur.accent) + $list }
        foreach ($c in $list) {
            $e = New-Object System.Windows.Controls.Border
            $e.Width = 30; $e.Height = 30; $e.CornerRadius = New-Object System.Windows.CornerRadius 15
            $e.Background = Get-Brush $c; $e.Margin = New-Thickness 0, 0, 8, 6
            $e.BorderThickness = New-Thickness 2
            $e.BorderBrush = if ([string]$ui.S.accent -eq $c) { Get-Brush 'Text' } else { [System.Windows.Media.Brushes]::Transparent }
            $e.Cursor = [System.Windows.Input.Cursors]::Hand; $e.Tag = $c
            $e.ToolTip = if ($c -eq [string]$ui.Cur.accent) { 'Сейчас на ПК' } else { $c }
            $e.Add_MouseLeftButtonUp({ Set-LookValue -Key 'accent' -Value ([string]$this.Tag) })
            [void]$wp.Children.Add($e)
        }
        [void]$sp.Children.Add($wp)
    }
    if ($Opt.Hint) { [void]$sp.Children.Add((New-Text -Text $Opt.Hint -Size 12 -Color 'Muted' -Wrap -Margin (0, 4, 0, 0))) }
    return $sp
}

function Update-LookView {
    $ui = $script:LkUi
    if (-not $ui -or -not $ui.S) { return }
    $titles = @{ desktop = 'Рабочий стол и тема'; icons = 'Значки на рабочем столе'; taskbar = 'Панель задач'; start = 'Меню Пуск'; clock = 'Часы'; explorer = 'Проводник'; context = 'Меню правой кнопки' }

    # пресеты
    $ui.Presets.Children.Clear()
    foreach ($p in (Get-LookPresets -Os $ui.Os -Build $ui.Build)) {
        $active = $true
        foreach ($k in $p.Set.Keys) {
            if ($ui.Os -eq 10 -and $k -in @('align', 'ctx')) { continue }
            if ($ui.Os -ne 10 -and $k -in @('small', 'pos')) { continue }
            if ($ui.S[$k] -ne $p.Set[$k]) { $active = $false; break }
        }
        $sp = New-Stack
        $hd = New-Object System.Windows.Controls.DockPanel
        if ($active) { $a = New-Text -Text 'выбрано' -Size 11 -Color 'Accent'; [System.Windows.Controls.DockPanel]::SetDock($a, 'Right'); [void]$hd.Children.Add($a) }
        [void]$hd.Children.Add((New-Text -Text $p.Name -Size 14 -Weight 'SemiBold'))
        [void]$sp.Children.Add($hd)
        [void]$sp.Children.Add((New-Text -Text $p.Desc -Size 12 -Color 'Muted' -Wrap -Margin (0, 6, 0, 0)))
        $card = New-Card -Child $sp -Padding (14, 12, 14, 12) -Background $(if ($active) { 'AccentDim' } else { 'Card' }) -Border $(if ($active) { 'Accent' } else { 'Line' })
        $card.Margin = New-Thickness 0, 0, 12, 0
        $card.Cursor = [System.Windows.Input.Cursors]::Hand
        $card.Tag = $p.Id
        $card.Add_MouseLeftButtonUp({ Use-LookPreset -Id ([string]$this.Tag) })
        [void]$ui.Presets.Children.Add($card)
    }

    # пример рабочего стола
    try { $ui.PreviewHost.Child = New-LookPreview } catch { Write-Log ('Внешний вид: пример не нарисовался - ' + $_.Exception.Message) 'err' }

    # кнопки зон
    $ui.Chips.Children.Clear()
    [void]$ui.Chips.Children.Add((New-Text -Text 'Или выберите:' -Size 12 -Color 'Muted' -Margin (0, 0, 10, 6)))
    foreach ($z in @(@('desktop', 'Тема и обои'), @('icons', 'Значки'), @('taskbar', 'Панель задач'), @('start', 'Пуск'), @('clock', 'Часы'), @('explorer', 'Проводник'), @('context', 'Меню ПКМ'))) {
        $b = New-Button -Text $z[1] -Kind Chip -Tag $z[0] -OnClick { Select-LookZone ([string]$this.Tag) }
        $b.Margin = New-Thickness 0, 0, 6, 6
        Set-ChipActive -Button $b -Active ($ui.Sel -eq $z[0])
        [void]$ui.Chips.Children.Add($b)
    }

    # панель настроек
    $ui.Panel.Children.Clear()
    [void]$ui.Panel.Children.Add((New-Text -Text 'ВЫБРАНО' -Size 11 -Color 'Muted'))
    [void]$ui.Panel.Children.Add((New-Text -Text $titles[$ui.Sel] -Size 17 -Weight 'Bold' -Margin (0, 4, 0, 16)))
    foreach ($o in (Get-LookOptions -Zone $ui.Sel -Os $ui.Os)) { [void]$ui.Panel.Children.Add((New-LookOption $o)) }

    # нижняя панель
    $ch = Get-LookChanges
    if (-not $ui.Busy) {
        $lbl = Get-LookLabels
        $ui.Bar.Text.Foreground = Get-Brush 'Text'
        $ui.Bar.Text.Text = if ($ch.Count -eq 0) { 'Изменений нет - выберите пресет или нажмите на элемент' } else { 'Изменено: ' + (@($ch.Keys | ForEach-Object { $lbl[$_] }) -join ', ') }
        $ui.Apply.IsEnabled = ($ch.Count -gt 0); $ui.Reset.IsEnabled = ($ch.Count -gt 0)
    }
}

function Use-LookPreset {
    param([string]$Id)
    $ui = $script:LkUi
    $p = @(Get-LookPresets -Os $ui.Os -Build $ui.Build | Where-Object { $_.Id -eq $Id })
    if (-not $p.Count) { return }
    foreach ($k in $p[0].Set.Keys) { $ui.S[$k] = $p[0].Set[$k] }
    if ($ui.Os -eq 10) { $ui.S.align = 'left'; $ui.S.ctx = 'classic' } else { $ui.S.small = $false; $ui.S.pos = 'bottom' }
    Update-LookView
}
