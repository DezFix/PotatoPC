# NAME: Остановить фоновую ИИ-службу Windows
# DESC: Служба WSAIFabricSvc держит ИИ-модели в памяти, на ПК с Copilot+ это могут быть гигабайты. Без неё не работают Recall, Click to Do и другие ИИ-функции на самом ПК, могут пропасть живые субтитры. Только Windows 11
# TAGS: 1,win11
# ICON: eye
# PRESET: potato,game
# CHECK: (Get-Service WSAIFabricSvc -ErrorAction Stop).StartType -eq 'Disabled'

#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"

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
    $name = 'WSAIFabricSvc'
    $svc = Get-Service -Name $name -ErrorAction SilentlyContinue
    if (-not $svc) { Write-Output "[=] ИИ-службы в этой Windows нет - ничего не менял."; exit 0 }
    if ($svc.StartType -ne 'Disabled') {
        $k = Get-ItemProperty -LiteralPath ('HKLM:\SYSTEM\CurrentControlSet\Services\' + $name) -ErrorAction Stop
        Save-Snapshot 'aiservice' ([pscustomobject]@{ Start = [int]$k.Start; Delayed = [int]$k.DelayedAutostart })
        Set-Service -Name $name -StartupType Disabled -ErrorAction Stop
    }
    Stop-Service -Name $name -Force -NoWait -ErrorAction SilentlyContinue
    if ((Get-Service -Name $name).StartType -ne 'Disabled') { throw "Windows не дала выключить службу" }
    Write-Output "[OK] ИИ-служба выключена. Память освободится полностью после перезагрузки."
    Write-Output "[*] Крупное обновление Windows может включить её снова."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
