# NAME: Отключить ускорение мыши
# DESC: Снимает «Повышенную точность установки указателя»: курсор и прицел сдвигаются ровно на столько, на сколько сдвинута мышь, а не зависят от скорости рывка. Включается сразу
# TAGS: 1
# ICON: gauge
# PRESET: game
# CHECK: Test-Reg 'HKCU:\Control Panel\Mouse' 'MouseSpeed' '0'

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
    $k = "HKCU:\Control Panel\Mouse"
    Save-Snapshot 'mouseaccel' @(Get-RegState @(@($k, 'MouseSpeed'), @($k, 'MouseThreshold1'), @($k, 'MouseThreshold2')))
    Set-Reg $k 'MouseSpeed' '0' 'String'
    Set-Reg $k 'MouseThreshold1' '0' 'String'
    Set-Reg $k 'MouseThreshold2' '0' 'String'
    # Реестр Windows читает только при входе - применяем и в текущем сеансе.
    try {
        Add-Type -Namespace PotatoPC -Name MouseApi -MemberDefinition '[DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint action, uint param, int[] vparam, uint flags);'
        # SPI_SETMOUSE: [порог1, порог2, ускорение]; SPIF_UPDATEINIFILE | SPIF_SENDCHANGE.
        [void][PotatoPC.MouseApi]::SystemParametersInfo(0x0004, 0, [int[]](0, 0, 0), 3)
    } catch { Write-Output "[!] В текущем сеансе не применилось - сработает после перезахода." }
    Write-Output "[OK] Ускорение мыши выключено."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
