# NAME: Включить UAC (контроль учётных записей)
# DESC: Программы не получают права админа молча. Возвращает заводское состояние, если UAC выключен (EnableLUA) или ползунок стоит на «Никогда не уведомлять». Остальные уровни не меняет
# TAGS: 1
# ICON: 🛡️
# PRESET: potato,office,game
# CHECK: Test-UacOn

#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"
try {
    $p = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System"
    if (-not (Test-Path $p)) { New-Item -Path $p -Force | Out-Null }
    $cur = 0
    try { $cur = [int](Get-ItemProperty -LiteralPath $p -Name "EnableLUA" -ErrorAction Stop).EnableLUA } catch {}
    # «Никогда не уведомлять»: EnableLUA остаётся 1, а запрос отключён этим значением. Нет значения - заводское (5).
    $consent = $null; $secure = $null
    try { $consent = [int](Get-ItemProperty -LiteralPath $p -Name "ConsentPromptBehaviorAdmin" -ErrorAction Stop).ConsentPromptBehaviorAdmin } catch {}
    try { $secure = [int](Get-ItemProperty -LiteralPath $p -Name "PromptOnSecureDesktop" -ErrorAction Stop).PromptOnSecureDesktop } catch {}
    $silent = ($consent -eq 0)
    if ($cur -eq 1 -and -not $silent) {
        Write-Output "[=] UAC уже включён. Ничего не менял."
        exit 0
    }
    # Снимок до изменения: откат вернёт исходное значение, а не «0».
    try {
        $backupDir = Join-Path $env:ProgramData 'PotatoPC\backups'
        if (-not (Test-Path -LiteralPath $backupDir)) { New-Item -ItemType Directory -Path $backupDir -Force -ErrorAction Stop | Out-Null }
        $file = Join-Path $backupDir ('uac-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.json')
        @{ Time = (Get-Date -Format 's'); EnableLUA = $cur; Silent = $silent; Consent = $consent; Secure = $secure } | ConvertTo-Json -Depth 3 |
            Out-File -LiteralPath $file -Encoding UTF8 -Force -ErrorAction Stop
        Write-Output ("[*] Исходное значение сохранено: " + $file)
    } catch {
        Write-Output ("[!] Не удалось сохранить исходное значение UAC: " + $_.Exception.Message)
    }
    Set-ItemProperty -LiteralPath $p -Name "EnableLUA" -Value 1 -Type DWord -Force
    $v = [int](Get-ItemProperty -LiteralPath $p -Name "EnableLUA" -ErrorAction Stop).EnableLUA
    if ($v -ne 1) { throw "EnableLUA не записался (стало $v)" }
    if ($silent) {
        Set-ItemProperty -LiteralPath $p -Name "ConsentPromptBehaviorAdmin" -Value 5 -Type DWord -Force
        Set-ItemProperty -LiteralPath $p -Name "PromptOnSecureDesktop" -Value 1 -Type DWord -Force
        if ([int](Get-ItemProperty -LiteralPath $p -Name "ConsentPromptBehaviorAdmin" -ErrorAction Stop).ConsentPromptBehaviorAdmin -ne 5) { throw "ConsentPromptBehaviorAdmin не записался" }
        Write-Output "[*] Ползунок UAC возвращён с «Никогда не уведомлять» на заводской уровень."
    }
    Write-Output ("[OK] UAC включён." + $(if ($cur -ne 1) { " Перезагрузись, чтобы применилось." } else { "" }))
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
