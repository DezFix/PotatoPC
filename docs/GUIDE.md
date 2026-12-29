# Guide

**English** · [Русский](GUIDE.ru.md)

What is in each section and how to run PotatoPC in different ways. The interface is in Russian, so the names of sections are given as they look in the program.

## Sections

| Section | What is inside |
|---|---|
| **Главная** (Home) | Information about the PC, system score, list of problems, the **Оптимизировать** (Optimize) button |
| **Твики** (Tweaks) | Search, presets, what a tweak changes, rollback, saving a set to a file |
| **Внешний вид** (Appearance) | Look of Windows |
| **Очистка** (Cleaning) | Temporary files, caches, Recycle Bin, shaders, a report on what was deleted. What takes up space, which program holds a file, search for identical files. Caches of open programs are skipped |
| **Реестр** (Registry) | Traces of viruses, hidden WMI autostart, a tampered Discord file, startup entries and tasks that lead nowhere, broken menu items. A copy is saved before a change |
| **Автозагрузка** (Startup) | Programs, tasks and services, their effect on startup time |
| **Программы** (Programs) | A catalog of 156 programs, search in winget and on GitHub, updates with winget: open programs can be closed or skipped. The workshop installs Microsoft Office and components for old games |
| **Удаление программ** (Uninstall) | Programs and Store apps, removal of several at once, search for leftovers |
| **Драйверы** (Drivers) | Signed drivers from Microsoft Update, devices with errors, backup and restore |
| **Сеть** (Network) | Speed, diagnostics, reset, DNS, saved Wi-Fi passwords, connections, tracing |
| **Пользователи** (Users) | Accounts, passwords, rights, automatic sign-in, moving user files to another disk |
| **Защита** (Protection) | Microsoft Defender, security settings, browser hijacking |
| **Обслуживание** (Maintenance) | Classic Windows panels, scheduled maintenance, PotatoPC data, portable version |
| **Ремонт** (Repair) | Search for problems, DISM and SFC, disk, network, Windows Update, Store, sound, printing |
| **Тест ПК** (PC test) | Processor, heat, memory, disk and SMART, battery, video, an HTML report |
| **История и откаты** (History and rollbacks) | Log of actions, rollback by section, restore points |

## Ways to run

**With a preset.** The tweaks page opens with the tweaks already marked. You apply them yourself.

```powershell
$env:POTATOPC_PRESET='office'; irm https://raw.githubusercontent.com/DezFix/PotatoPC/main/menu.ps1 | iex
```

| Value | For whom |
|---|---|
| `potato` | Weak PC |
| `office` | Work and study |
| `game` | Games |

**With your own set.** Mark tweaks on one PC, press **Набор** (Set) and save them to a file. On another PC give the path or an https link to it:

```powershell
$env:POTATOPC_TWEAKS='D:\set.json'; irm https://raw.githubusercontent.com/DezFix/PotatoPC/main/menu.ps1 | iex
```

**With a check of the archive.** Compares the archive with a hash you already know:

```powershell
.\Install-PotatoPC.ps1 -ExpectedHash '<SHA256_ZIP>'
```

**Portable version.** Open **Обслуживание** (Maintenance) and press **Создать на флешке…** (Create on a flash drive). The `PotatoPC` folder appears there, start it with `Запустить PotatoPC.cmd`. The log, history and reports are kept in its `data` folder. Tweaks, rollbacks, cleaning and Windows repair work without the internet.
