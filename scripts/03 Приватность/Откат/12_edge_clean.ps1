# NAME: Откат: Edge как было
# DESC: Снимает политики PotatoPC для Edge - покупки, боковая панель, новости и фоновый запуск снова по настройкам Edge
# TAGS: 1
# ICON: undo

#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"

function Set-Reg($Path, $Name, $Value, $Type = "DWord") {
    if (-not (Test-Path -LiteralPath $Path)) { New-Item -Path $Path -Force | Out-Null }
    Set-ItemProperty -LiteralPath $Path -Name $Name -Value $Value -Type $Type -Force
}
function Del-Prop($Path, $Name) {
    try { Remove-ItemProperty -LiteralPath $Path -Name $Name -Force -ErrorAction Stop } catch {}
}
function Get-FirstSnapshot([string]$Kind) {
    $dir = Join-Path $env:ProgramData 'PotatoPC\backups'
    $f = @(Get-ChildItem -LiteralPath $dir -Filter ($Kind + '-*.json') -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime | Select-Object -First 1)
    if ($f.Count -eq 0) { return $null }
    try { return (Get-Content -LiteralPath $f[0].FullName -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop) } catch { return $null }
}
function Clear-Snapshots([string]$Kind) {
    $dir = Join-Path $env:ProgramData 'PotatoPC\backups'
    Get-ChildItem -LiteralPath $dir -Filter ($Kind + '-*.json') -File -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
}
function Restore-RegState($State) {
    # Снимок твика: значение было - пишем его обратно, не было - удаляем.
    foreach ($s in @($State)) {
        if (-not $s -or -not $s.Path) { continue }
        if ($s.Exists) { Set-Reg $s.Path $s.Name $s.Value $s.Kind } else { Del-Prop $s.Path $s.Name }
    }
}
try {
    $snap = Get-FirstSnapshot 'edgeclean'
    if ($snap) { Restore-RegState $snap; Write-Output "[*] Возвращено как было до PotatoPC." }
    else {
        Del-Prop "HKLM:\SOFTWARE\Policies\Microsoft\Edge" 'StartupBoostEnabled'
        Del-Prop "HKLM:\SOFTWARE\Policies\Microsoft\Edge" 'BackgroundModeEnabled'
        Del-Prop "HKLM:\SOFTWARE\Policies\Microsoft\Edge" 'HubsSidebarEnabled'
        Del-Prop "HKLM:\SOFTWARE\Policies\Microsoft\Edge" 'EdgeShoppingAssistantEnabled'
        Del-Prop "HKLM:\SOFTWARE\Policies\Microsoft\Edge" 'ShowRecommendationsEnabled'
        Del-Prop "HKLM:\SOFTWARE\Policies\Microsoft\Edge" 'SpotlightExperiencesAndRecommendationsEnabled'
        Del-Prop "HKLM:\SOFTWARE\Policies\Microsoft\Edge" 'PromotionalTabsEnabled'
        Del-Prop "HKLM:\SOFTWARE\Policies\Microsoft\Edge" 'ShowMicrosoftRewards'
        Del-Prop "HKLM:\SOFTWARE\Policies\Microsoft\Edge" 'EdgeFollowEnabled'
        Del-Prop "HKLM:\SOFTWARE\Policies\Microsoft\Edge" 'NewTabPageContentEnabled'
        Del-Prop "HKLM:\SOFTWARE\Policies\Microsoft\Edge" 'NewTabPageHideDefaultTopSites'
        Del-Prop "HKLM:\SOFTWARE\Policies\Microsoft\Edge" 'HideFirstRunExperience'
        Del-Prop "HKLM:\SOFTWARE\Policies\Microsoft\Edge" 'PersonalizationReportingEnabled'
        Del-Prop "HKLM:\SOFTWARE\Policies\Microsoft\Edge" 'DiagnosticData'
        Del-Prop "HKLM:\SOFTWARE\Policies\Microsoft\Edge" 'UserFeedbackAllowed'
        Del-Prop "HKLM:\SOFTWARE\Policies\Microsoft\Edge" 'ConfigureDoNotTrack'
        Write-Output "[*] Снимка нет - снимаю политики."
    }
    Clear-Snapshots 'edgeclean'
    Write-Output "[OK] Готово. Перезапустите Edge."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
