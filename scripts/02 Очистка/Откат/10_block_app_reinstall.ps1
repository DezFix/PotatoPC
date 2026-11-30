# NAME: Откат: Разрешить установку Outlook и Dev Home
# DESC: Возвращает задания установки нового Outlook и Dev Home, которые убрал PotatoPC
# TAGS: 1
# ICON: undo

#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"
try {
    $dir = Join-Path $env:ProgramData 'PotatoPC\backups'
    $files = @(Get-ChildItem -LiteralPath $dir -Filter 'appreinstall-*.reg' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime)
    if ($files.Count -eq 0) { Write-Output "[=] Сохранённых заданий нет - возвращать нечего."; exit 0 }
    $bad = 0
    foreach ($f in $files) {
        $prev = $ErrorActionPreference; $ErrorActionPreference = "Continue"
        & reg.exe import $f.FullName 2>&1 | Out-Null
        $code = $LASTEXITCODE
        $ErrorActionPreference = $prev
        if ($code -eq 0) { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction SilentlyContinue }
        else { $bad++; Write-Output ("[!] Не удалось вернуть: " + $f.Name) }
    }
    if ($bad -gt 0) { throw ("не вернулось заданий: " + $bad) }
    Write-Output "[OK] Задания установки возвращены."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
