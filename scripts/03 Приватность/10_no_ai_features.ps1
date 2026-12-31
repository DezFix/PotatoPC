# NAME: Отключить ИИ-функции: Click to Do, Параметры, Paint, Блокнот
# DESC: Click to Do (анализ экрана, как Recall), ИИ-агент в «Параметрах» (в редакции Pro Windows может не послушаться) и облачный ИИ в Paint (Cocreator, генерация картинок) и Блокноте выключены политиками. Текст и картинки не уходят в облако. Только Windows 11
# TAGS: 1,win11
# ICON: eye
# PRESET: potato,office,game
# CHECK: (Test-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI' 'DisableClickToDo' 1) -and (Test-Reg 'HKLM:\SOFTWARE\Policies\WindowsNotepad' 'DisableAIFeatures' 1) -and (Test-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI' 'DisableSettingsAgent' 1)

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
    $paint = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint"
    $set = @(
        @("HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI", 'DisableClickToDo', 1),
        @("HKCU:\Software\Policies\Microsoft\Windows\WindowsAI", 'DisableClickToDo', 1),
        # Официально политика заявлена для Enterprise и Education, в Pro - без гарантий.
        @("HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI", 'DisableSettingsAgent', 1),
        @($paint, 'DisableCocreator', 1),
        @($paint, 'DisableImageCreator', 1),
        @($paint, 'DisableGenerativeFill', 1),
        @("HKLM:\SOFTWARE\Policies\WindowsNotepad", 'DisableAIFeatures', 1)
    )
    Save-Snapshot 'aifeatures' @(Get-RegState @($set | ForEach-Object { ,@($_[0], $_[1]) }))
    foreach ($s in $set) { Set-Reg $s[0] $s[1] $s[2] }
    Write-Output "[OK] ИИ-функции выключены. Paint и Блокнот подхватят это при следующем запуске, Click to Do - после перезагрузки."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
