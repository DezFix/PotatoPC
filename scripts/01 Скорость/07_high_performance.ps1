# NAME: Схема питания «Высокая производительность»
# DESC: Включает план powercfg 8c5e7fda…: без экономии CPU. Где планов нет (ноутбуки с современным ждущим режимом) - режим питания «Макс. производительность». На ноутбуке быстрее съест батарею. Вне пресетов: на Ryzen 9 с 3D-кэшем и двумя блоками ядер (7950X3D, 9950X3D) игры могут стать медленнее, а на других новых процессорах разница мала
# TAGS: 1
# ICON: 🔌
# CHECK: ((powercfg /getactivescheme | Out-String) -match '8c5e7fda|Высокая производительность|High performance') -or (Test-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes' 'ActiveOverlayAcPowerScheme' 'ded574b5-45a0-4f42-8737-46345c09c238')

# powercfg /setactive и /duplicatescheme пишут в HKLM — без прав админа скрипт
# падал на первой же команде, а откат 07_undo_speed права требовал.
#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"
try {
    # powercfg пишет ошибки в stderr, а при $ErrorActionPreference='Stop' перенаправление
    # 2>&1 по нативной команде даёт terminating error - до $LASTEXITCODE управление не
    # доходит. Из-за этого весь аварийный путь (создание своей схемы) был мёртвым кодом:
    # на ноутбуке без плана «Высокая производительность» скрипт падал сразу.
    function Invoke-Powercfg {
        param([Parameter(ValueFromRemainingArguments = $true)][string[]]$PcArgs)
        $prev = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        try {
            $raw = & powercfg @PcArgs 2>&1
            return [PSCustomObject]@{ Code = $LASTEXITCODE; Text = (($raw | Out-String).Trim()) }
        } finally { $ErrorActionPreference = $prev }
    }

    $guid = "8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c"
    $activeGuid = ''
    $why = ''
    $r = Invoke-Powercfg /setactive $guid
    if ($r.Code -eq 0) { $activeGuid = $guid }
    else {
        # Запасной вариант: своя схема от текущей
        $dup = Invoke-Powercfg -duplicatescheme $guid
        $dupMatches = [regex]::Matches($dup.Text, '(?i)[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}')
        if ($dup.Code -eq 0 -and $dupMatches.Count -gt 0) {
            $g = $dupMatches[$dupMatches.Count - 1].Value
            $r = Invoke-Powercfg /setactive $g
            if ($r.Code -eq 0) { $activeGuid = $g } else { $why = "powercfg /setactive: " + $r.Text }
        } else { $why = "powercfg -duplicatescheme: " + $dup.Text }
    }
    if ($activeGuid) {
        $verify = Invoke-Powercfg /getactivescheme
        if ($verify.Code -ne 0 -or $verify.Text -notmatch [regex]::Escape($activeGuid)) {
            throw ("Не удалось подтвердить активную схему: код " + $verify.Code + "; " + $verify.Text)
        }
        Write-Output "[OK] План 'Высокая производительность' включен."
        exit 0
    }
    # Ноутбуки с «современным ждущим режимом» (частый случай на Windows 11, бывает и на 10)
    # знают только «Сбалансированную» схему - других планов там нет совсем. Вместо плана
    # ставим режим питания «Максимальная производительность» (ползунок в Параметрах).
    Write-Output ("[*] Схемы питания на этом ПК недоступны (" + $why + "). Включаю режим питания «Макс. производительность».")
    Add-Type -Namespace PotatoPC -Name PowerMode -MemberDefinition @'
[DllImport("powrprof.dll")] public static extern uint PowerSetActiveOverlayScheme(ref Guid scheme);
[DllImport("powrprof.dll")] public static extern uint PowerGetEffectiveOverlayScheme(out Guid scheme);
'@
    $best = [guid]'ded574b5-45a0-4f42-8737-46345c09c238'
    $rc = [PotatoPC.PowerMode]::PowerSetActiveOverlayScheme([ref]$best)
    if ($rc -ne 0) { throw ("режим питания не переключился, код " + $rc) }
    $now = [guid]::Empty
    [void][PotatoPC.PowerMode]::PowerGetEffectiveOverlayScheme([ref]$now)
    if ($now -ne $best) { throw "режим питания не подтвердился" }
    Write-Output "[OK] Режим питания «Максимальная производительность» включен."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
