# NAME: Не ставить программы производителей устройств
# DESC: При подключении мыши, клавиатуры или наушников Windows сама скачивает «фирменные» программы (Razer, Logitech и т.п.) и значки из интернета. Запрещает это. Драйверы ставятся как обычно; нужную программу можно поставить вручную
# TAGS: 2
# ICON: ban
# PRESET: potato,office
# CHECK: (Test-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Device Metadata' 'PreventDeviceMetadataFromNetwork' 1) -and (Test-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Device Installer' 'DisableCoInstallers' 1)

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
        @("HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Device Metadata", 'PreventDeviceMetadataFromNetwork', 1),
        @("HKLM:\SOFTWARE\Policies\Microsoft\Windows\Device Metadata", 'PreventDeviceMetadataFromNetwork', 1),
        # Соустановщики (co-installers) - через них драйвер мыши тянет за собой Razer Synapse и подобное.
        @("HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Device Installer", 'DisableCoInstallers', 1)
    )
    Save-Snapshot 'deviceapps' @(Get-RegState @($set | ForEach-Object { ,@($_[0], $_[1]) }))
    foreach ($s in $set) { Set-Reg $s[0] $s[1] $s[2] }
    Write-Output "[OK] Программы производителей устройств больше не ставятся сами. Уже установленные не удаляются."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
