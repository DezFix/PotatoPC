# NAME: Отключить Кортану и веб-поиск в Пуске
# DESC: Кортана, Bing и рекламные «основные моменты» в поиске выключены (на Win11 - отдельной политикой). Пуск ищет только файлы на ПК, без интернета, и быстрее. Нужен перезаход
# TAGS: 1
# ICON: 🎤
# PRESET: potato,office,game
# CHECK: (Test-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search' 'DisableWebSearch' 1) -and (Test-Reg 'HKCU:\Software\Policies\Microsoft\Windows\Explorer' 'DisableSearchBoxSuggestions' 1)

#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"
try {
    $items = @(
        @{ Path = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search"; Name = "AllowCortana"; Value = 0; Type = "DWord" },
        @{ Path = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search"; Name = "AllowCloudSearch"; Value = 0; Type = "DWord" },
        @{ Path = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search"; Name = "DisableWebSearch"; Value = 1; Type = "DWord" },
        @{ Path = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Search"; Name = "CortanaConsent"; Value = 0; Type = "DWord" },
        # Windows 10: Bing в поиске.
        @{ Path = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Search"; Name = "BingSearchEnabled"; Value = 0; Type = "DWord" },
        # Windows 11 не смотрит на DisableWebSearch - Bing там выключает только эта политика.
        @{ Path = "HKCU:\Software\Policies\Microsoft\Windows\Explorer"; Name = "DisableSearchBoxSuggestions"; Value = 1; Type = "DWord" },
        # «Основные моменты поиска» (рекламные картинки и подсказки в окне поиска), Win10 21H2+ и Win11.
        @{ Path = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search"; Name = "EnableDynamicContentInWSB"; Value = 0; Type = "DWord" },
        @{ Path = "HKCU:\Software\Microsoft\Windows\CurrentVersion\SearchSettings"; Name = "IsDynamicSearchBoxEnabled"; Value = 0; Type = "DWord" }
    )
    foreach ($i in $items) {
        if (-not (Test-Path $i.Path)) { New-Item -Path $i.Path -Force | Out-Null }
        Set-ItemProperty -Path $i.Path -Name $i.Name -Value $i.Value -Type $i.Type -Force
    }
    Write-Output "[OK] Кортана и Bing в поиске выключены. Перезайди в систему."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
