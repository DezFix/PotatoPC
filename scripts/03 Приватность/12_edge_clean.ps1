# NAME: Почистить Microsoft Edge
# DESC: Политиками: Edge не висит в памяти после закрытия, без покупок, боковой панели, новостей и рекламы на новой вкладке, без телеметрии. В настройках Edge появится «Управляется организацией» - это нормально
# TAGS: 1
# ICON: globe
# PRESET: potato,office,game
# CHECK: (Test-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' 'StartupBoostEnabled' 0) -and (Test-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' 'EdgeShoppingAssistantEnabled' 0)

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
    $set = @(
        @("HKLM:\SOFTWARE\Policies\Microsoft\Edge", 'StartupBoostEnabled', 0),
        @("HKLM:\SOFTWARE\Policies\Microsoft\Edge", 'BackgroundModeEnabled', 0),
        @("HKLM:\SOFTWARE\Policies\Microsoft\Edge", 'HubsSidebarEnabled', 0),
        @("HKLM:\SOFTWARE\Policies\Microsoft\Edge", 'EdgeShoppingAssistantEnabled', 0),
        @("HKLM:\SOFTWARE\Policies\Microsoft\Edge", 'ShowRecommendationsEnabled', 0),
        @("HKLM:\SOFTWARE\Policies\Microsoft\Edge", 'SpotlightExperiencesAndRecommendationsEnabled', 0),
        @("HKLM:\SOFTWARE\Policies\Microsoft\Edge", 'PromotionalTabsEnabled', 0),
        @("HKLM:\SOFTWARE\Policies\Microsoft\Edge", 'ShowMicrosoftRewards', 0),
        @("HKLM:\SOFTWARE\Policies\Microsoft\Edge", 'EdgeFollowEnabled', 0),
        @("HKLM:\SOFTWARE\Policies\Microsoft\Edge", 'NewTabPageContentEnabled', 0),
        @("HKLM:\SOFTWARE\Policies\Microsoft\Edge", 'NewTabPageHideDefaultTopSites', 1),
        @("HKLM:\SOFTWARE\Policies\Microsoft\Edge", 'HideFirstRunExperience', 1),
        @("HKLM:\SOFTWARE\Policies\Microsoft\Edge", 'PersonalizationReportingEnabled', 0),
        @("HKLM:\SOFTWARE\Policies\Microsoft\Edge", 'DiagnosticData', 0),
        @("HKLM:\SOFTWARE\Policies\Microsoft\Edge", 'UserFeedbackAllowed', 0),
        @("HKLM:\SOFTWARE\Policies\Microsoft\Edge", 'ConfigureDoNotTrack', 1)
    )
    Save-Snapshot 'edgeclean' @(Get-RegState @($set | ForEach-Object { ,@($_[0], $_[1]) }))
    foreach ($s in $set) { Set-Reg $s[0] $s[1] $s[2] }
    Write-Output "[OK] Edge почищен. Изменения - при следующем запуске Edge (если он открыт, закройте его)."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
