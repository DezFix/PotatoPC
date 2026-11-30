# NAME: Обновления не перезагружают ПК посреди работы
# DESC: Windows не перезагружается сама, пока вы в системе, а «активные часы» растянуты на 8:00-02:00. Плюс выключено «Получать новые функции сразу» - сырые функции не приходят раньше исправлений. Обновления ставятся как обычно
# TAGS: 1
# ICON: clock
# PRESET: potato,office,game
# CHECK: Test-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' 'NoAutoRebootWithLoggedOnUsers' 1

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
    $au = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU"
    $ux = "HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings"
    $set = @(
        @($au, 'NoAutoRebootWithLoggedOnUsers', 1),
        # Активные часы - максимум 18 часов: с 8 утра до 2 ночи.
        @($ux, 'SmartActiveHoursState', 0),
        @($ux, 'ActiveHoursStart', 8),
        @($ux, 'ActiveHoursEnd', 2),
        # «Получать последние обновления, как только они станут доступны» (Win10 22H2 и Win11).
        @($ux, 'IsContinuousInnovationOptedIn', 0)
    )
    Save-Snapshot 'wureboot' @(Get-RegState @($set | ForEach-Object { ,@($_[0], $_[1]) }))
    foreach ($s in $set) { Set-Reg $s[0] $s[1] $s[2] }
    Write-Output "[OK] Перезагрузка для обновлений - только когда вы сами её выберете или выйдете из системы."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
