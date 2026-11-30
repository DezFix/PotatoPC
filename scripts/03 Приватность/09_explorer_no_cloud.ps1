# NAME: Проводник без облачных файлов Office.com
# DESC: «Быстрый доступ» и «Главная» перестают подтягивать файлы из облака Microsoft 365: меньше данных уходит в сеть, Проводник не ждёт ответа сервера при открытии
# TAGS: 1
# ICON: folder
# PRESET: potato,office,game
# CHECK: Test-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer' 'ShowCloudFilesInQuickAccess' 0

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
    $e = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer"
    Save-Snapshot 'explorercloud' @(Get-RegState @(,@($e, 'ShowCloudFilesInQuickAccess')))
    Set-Reg $e 'ShowCloudFilesInQuickAccess' 0
    Write-Output "[OK] Облачные файлы в Проводнике выключены. Открой Проводник заново."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
