# NAME: Убрать рекламу и рекомендации из Пуска
# DESC: Win11: без рекомендуемых приложений, советов и уведомлений аккаунта Microsoft в Пуске. Win10: без «предложений» в Пуске. Недавние файлы и закреплённое не трогает
# TAGS: 1
# ICON: ban
# PRESET: potato,office,game
# CHECK: Test-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'Start_IrisRecommendations' 0

#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"

function Set-Reg($Path, $Name, $Value, $Type = "DWord") {
    if (-not (Test-Path -LiteralPath $Path)) { New-Item -Path $Path -Force | Out-Null }
    Set-ItemProperty -LiteralPath $Path -Name $Name -Value $Value -Type $Type -Force
}
function Get-RegState([object[]]$Items) {
    # Как было: для каждой пары [путь, имя] - есть ли значение, само значение и его тип.
    foreach ($i in $Items) {
        $o = [ordered]@{ Path = $i[0]; Name = $i[1]; Exists = $false; Value = $null; Kind = 'DWord' }
        try {
            $k = Get-Item -LiteralPath $i[0] -ErrorAction Stop
            if (@($k.GetValueNames()) -contains $i[1]) {
                $o.Exists = $true
                $o.Value = $k.GetValue($i[1], $null, 'DoNotExpandEnvironmentNames')
                $o.Kind = [string]$k.GetValueKind($i[1])
            }
        } catch {}
        [pscustomobject]$o
    }
}
function Save-Snapshot([string]$Kind, $Data) {
    try {
        $dir = Join-Path $env:ProgramData 'PotatoPC\backups'
        if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
        $f = Join-Path $dir ($Kind + '-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.json')
        ConvertTo-Json -InputObject @($Data) -Depth 5 | Out-File -LiteralPath $f -Encoding UTF8 -Force
        Write-Output ("[*] Как было - сохранено: " + $f)
    } catch { Write-Output ("[!] Снимок не сохранён: " + $_.Exception.Message) }
}
try {
    $adv = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
    $cdm = "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"
    $pol = "HKCU:\Software\Policies\Microsoft\Windows\Explorer"
    $set = @(
        # Windows 11: советы, ярлыки и новые приложения в «Рекомендуем».
        @($adv, 'Start_IrisRecommendations', 0),
        # Windows 11: «Резервное копирование в OneDrive», «Завершите настройку аккаунта» в меню профиля.
        @($adv, 'Start_AccountNotifications', 0),
        # Windows 11 23H2+: сайты из истории браузера в «Рекомендуем».
        @($pol, 'HideRecommendedPersonalizedSites', 1),
        # Windows 10: «Иногда показывать предложения в меню Пуск» (реклама приложений Store).
        @($cdm, 'SubscribedContent-338388Enabled', 0),
        @($cdm, 'SystemPaneSuggestionsEnabled', 0)
    )
    Save-Snapshot 'startads' @(Get-RegState @($set | ForEach-Object { ,@($_[0], $_[1]) }))
    foreach ($s in $set) { Set-Reg $s[0] $s[1] $s[2] }
    Write-Output "[OK] Реклама в Пуске выключена. Пуск обновится после перезахода в систему."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
