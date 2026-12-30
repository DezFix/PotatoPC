# NAME: Не раздавать обновления через интернет
# DESC: Windows может раздавать обновления чужим ПК в интернете, как торрент. Оставляем обмен только внутри своей сети: в офисе обновление скачивается из интернета меньше раз. В домене недоступен
# TAGS: 1,nodomain
# ICON: network
# PRESET: potato,office,game
# CHECK: Test-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' 'DODownloadMode' 1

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
    $k = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization"
    Save-Snapshot 'p2pupdates' @(Get-RegState @(,@($k, 'DODownloadMode')))
    # 1 - серверы Microsoft и ПК за тем же роутером; 3 (бывает в Windows) - ещё и чужие ПК в интернете.
    Set-Reg $k 'DODownloadMode' 1
    Write-Output "[OK] Обновления раздаются только внутри своей сети."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
