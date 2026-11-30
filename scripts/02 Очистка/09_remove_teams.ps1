# NAME: Удалить Microsoft Teams
# DESC: Удаляет приложение Teams (личное и рабочее, пакет MSTeams) и убирает его из автозагрузки: минус процесс на 300-500 МБ памяти. НЕ ставить, если Teams нужен для работы
# TAGS: 2
# ICON: trash
# PRESET: potato,game
# CHECK: -not (Get-AppxPackage -Name 'MSTeams' -ErrorAction SilentlyContinue)
# TIMEOUT: 600

#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"
try {
    $app = "MSTeams"
    # Запущенный Teams не даёт удалить пакет.
    Get-Process -Name 'ms-teams', 'msteams' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    $n = 0; $nProv = 0; $errors = 0
    foreach ($pkg in @(Get-AppxPackage -Name $app -ErrorAction Stop)) {
        try { Remove-AppxPackage -Package $pkg.PackageFullName -ErrorAction Stop; $n++ }
        catch { $errors++; Write-Output ("[!] " + $pkg.Name + ": " + $_) }
    }
    foreach ($prov in @(Get-AppxProvisionedPackage -Online -ErrorAction Stop | Where-Object { $_.DisplayName -eq $app })) {
        try { Remove-AppxProvisionedPackage -Online -PackageName $prov.PackageName -ErrorAction Stop | Out-Null; $nProv++ }
        catch { $errors++; Write-Output ("[!] " + $app + " (образ): " + $_) }
    }
    if ($n -eq 0 -and $nProv -eq 0 -and $errors -eq 0) { Write-Output "[=] Teams на этом ПК не установлен." }
    else { Write-Output ("[*] Удалено: " + $n + "; из образа: " + $nProv) }
    if ($errors -gt 0) { throw ("не удалось удалить пакетов: " + $errors + " (закрой Teams и прогони ещё раз)") }
    Write-Output "[OK] Teams удалён. Понадобится - поставь из Microsoft Store или с сайта Microsoft."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
