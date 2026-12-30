# NAME: Закрепить SmartScreen: проверка скачанных программ
# DESC: Перед запуском неизвестной программы из интернета Windows предупреждает. Твик включает проверку, если её выключил «оптимизатор», и не даёт отключить её в настройках. Свою программу по-прежнему можно запустить: «Подробнее» > «Выполнить в любом случае»
# TAGS: 1
# ICON: shield
# PRESET: office
# CHECK: Test-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'EnableSmartScreen' 1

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
    $k = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System"
    $before = @(Get-RegState @(@($k, 'EnableSmartScreen'), @($k, 'ShellSmartScreenLevel')))
    # Уже включено политикой - не трогаем: там может стоять более строгий уровень Block.
    if ($before[0].Exists -and [int]$before[0].Value -eq 1) { Write-Output "[=] SmartScreen уже закреплён политикой. Ничего не менял."; exit 0 }
    Save-Snapshot 'smartscreen' $before
    # Warn - предупредить, но оставить человеку выбор; Block запустить не даёт.
    Set-Reg $k 'ShellSmartScreenLevel' 'Warn' 'String'
    Set-Reg $k 'EnableSmartScreen' 1
    Write-Output "[OK] SmartScreen включён и закреплён."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
