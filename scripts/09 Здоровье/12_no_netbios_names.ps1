# NAME: Не искать компьютеры через NetBIOS (перехват паролей)
# DESC: Вместе с твиком LLMNR закрывает атаку Responder: Windows перестаёт спрашивать имя компьютера у всей сети подряд. Старые NAS, принтеры и общие папки могут перестать открываться по имени - тогда по IP-адресу или через откат. Нужна перезагрузка
# TAGS: 2
# ICON: lock
# CHECK: Test-Reg 'HKLM:\SYSTEM\CurrentControlSet\Services\NetBT\Parameters' 'NodeType' 2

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
    $k = "HKLM:\SYSTEM\CurrentControlSet\Services\NetBT\Parameters"
    Save-Snapshot 'netbios' @(Get-RegState @(,@($k, 'NodeType')))
    # 2 (P-node) - имена только через WINS-сервер, без широковещательных запросов.
    # Действует на все сетевые карты сразу, и на те, что появятся позже.
    Set-Reg $k 'NodeType' 2
    Write-Output "[OK] Поиск имён через NetBIOS выключен. Перезагрузи ПК."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
