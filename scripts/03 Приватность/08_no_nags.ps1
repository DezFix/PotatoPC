# NAME: Убрать навязчивые предложения Windows
# DESC: Без экрана «Давайте завершим настройку» и «Добро пожаловать» после обновлений, рекламы и предложений OneDrive и Microsoft 365 в Параметрах, значка Spotlight на рабочем столе и рекламы по данным диагностики
# TAGS: 1
# ICON: ban
# PRESET: potato,office,game
# CHECK: (Test-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement' 'ScoobeSystemSettingEnabled' 0) -and (Test-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\SystemSettings\AccountNotifications' 'EnableAccountNotifications' 0)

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
    $cdm = "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"
    $cc = "HKCU:\Software\Policies\Microsoft\Windows\CloudContent"
    $set = @(
        # «Давайте завершим настройку устройства» после крупных обновлений (Win10 и Win11).
        @("HKCU:\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement", 'ScoobeSystemSettingEnabled', 0),
        # «Что нового» / «Добро пожаловать» после обновлений.
        @($cdm, 'SubscribedContent-310093Enabled', 0),
        # Рекомендуемое содержимое в приложении «Параметры».
        @($cdm, 'SubscribedContent-338393Enabled', 0),
        @($cdm, 'SubscribedContent-353694Enabled', 0),
        @($cdm, 'SubscribedContent-353696Enabled', 0),
        # Windows 11: уведомления об аккаунте Microsoft в «Параметрах» (OneDrive, Microsoft 365).
        @("HKCU:\Software\Microsoft\Windows\CurrentVersion\SystemSettings\AccountNotifications", 'EnableAccountNotifications', 0),
        # Windows 11: значок «Узнать об изображении» (Bing) на рабочем столе.
        @($cc, 'DisableSpotlightCollectionOnDesktop', 1),
        # Персональная реклама и советы по данным диагностики.
        @($cc, 'DisableTailoredExperiencesWithDiagnosticData', 1),
        @("HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy", 'TailoredExperiencesWithDiagnosticDataEnabled', 0)
    )
    Save-Snapshot 'nags' @(Get-RegState @($set | ForEach-Object { ,@($_[0], $_[1]) }))
    foreach ($s in $set) { Set-Reg $s[0] $s[1] $s[2] }
    Write-Output "[OK] Навязчивые предложения выключены. Полностью - после перезахода в систему."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
