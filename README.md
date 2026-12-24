<div align="center">

# PotatoPC

**Speeds up, cleans, protects and checks Windows 10 and 11**

[![License](https://img.shields.io/badge/license-GPL--3.0-blue)](LICENSE)
![Platform](https://img.shields.io/badge/platform-Windows%2010%20%7C%2011-blue)

**English** · [Русский](README.ru.md)

[Website](https://dezfix.github.io/potatopc/) · [Your own plugins](docs/PLUGINS.md) · [Report a bug](https://github.com/DezFix/PotatoPC/issues)

</div>

PotatoPC finds what slows a computer down and helps to fix it. It is made first of all for weak PCs. Changes can be undone, and nothing is applied until you press the button. The interface is in Russian.

## Features

- **System score.** Speed, cleanliness, privacy and security from 0 to 100, with a list of problems and ways to fix them.
- **Tweaks.** Ready sets for a weak PC, office and games. You can see what a tweak changes, whether it is applied, and undo it.
- **Cleaning.** Temporary files, caches of browsers, games and programs. Your own folders are protected.
- **Programs and drivers.** Installs programs from winget and GitHub, updates them, removes them with their leftovers, updates and backs up drivers.
- **Network.** Speed, step-by-step diagnostics, choice of a fast DNS.
- **Repair.** Fixes Windows, the network, updates, sound and printing.
- **PC test.** Processor, heat, memory, disk, battery and video, with a report for a client.
- **Work without the internet.** A portable version on a flash drive.

All sections are described in the [guide](docs/GUIDE.md).

## Run

| Way | Who it is for |
|---|---|
| By link | Most people. Nothing to install |
| From a folder | If you have downloaded the project |
| Portable version | For a PC without the internet |

By link, in PowerShell:

```powershell
irm https://raw.githubusercontent.com/DezFix/PotatoPC/main/menu.ps1 | iex
```

From a folder:

```powershell
powershell -STA -NoProfile -ExecutionPolicy Bypass -File menu.ps1
```

The program needs administrator rights and asks for them itself. With the link it downloads the `main` branch and compares every file with `SHA256SUMS` before the start. The portable version and other ways are in the [guide](docs/GUIDE.md#ways-to-run).

## Quick start

1. Run the program and look at the score on **Главная** (Home).
2. Press **Оптимизировать** (Optimize) or open a problem from the list.
3. On **Твики** (Tweaks) choose a set, look through it and press **Применить** (Apply).
4. If something went wrong, open **История и откаты** (History and rollbacks).

## Limitations

- **Read what you change.** Tweaks marked as risky can turn off functions you need. Leave **Точка восстановления** (Restore point) checked when you apply them.
- **Cleaning and other one-time actions cannot be undone.** They have no rollback.
- **Other people's plugins run with administrator rights.** Use only those you trust.
- **Without the internet** programs and drivers cannot be installed.

## Documentation

| Document | What it covers |
|---|---|
| [Guide](docs/GUIDE.md) | Sections of the program, ways to run, sets of tweaks |
| [Plugins](docs/PLUGINS.md) | How to add your own tweak or tab |
| [Cleaning rules](cleaner/README.md) | Where the paths come from and what is never cleaned |
| [Development](docs/DEVELOPMENT.md) | Structure, tests, file check |

## Build

There is nothing to build: these are PowerShell scripts. After any change, update `SHA256SUMS`, otherwise the start by link will not work:

```powershell
tools\New-ReleaseHashes.ps1
```

## Support

PotatoPC is free. If you find it useful, you can support it on [Ko-fi](https://ko-fi.com/dezfix).

## License

[GPL-3.0](LICENSE), Copyright (C) 2026 PotatoPS Team. The potato logo is based on [Twemoji](https://github.com/twitter/twemoji) (CC BY 4.0). Sources of the cleaning rules are listed [separately](cleaner/README.md).
