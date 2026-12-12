# Gonix

**English** · [Español](README.es.md)

Gonix is a free, open-source Windows 11 debloater and optimizer built with Windows PowerShell. It lets you customize Windows privacy and system settings, remove selected preinstalled apps, manage packages with WinGet, and review or undo supported changes.

![Windows PowerShell 5.1](https://img.shields.io/badge/Windows%20PowerShell-5.1-blue.svg)
![Windows 11](https://img.shields.io/badge/Windows-11-0078D4.svg)
![MIT License](https://img.shields.io/badge/license-MIT-green.svg)

[Official site](https://ggonn-arg.github.io/gonix/) · [User guide](https://ggonn-arg.github.io/gonix/guide/) · [Privacy](https://ggonn-arg.github.io/gonix/privacy/) · [Release v1.1.0](https://github.com/ggonn-arg/gonix/releases/tag/v1.1.0)

This guide covers the published [v1.1.0 source](https://github.com/ggonn-arg/gonix/tree/v1.1.0).

<a name="índice"></a>

## Contents

[Requirements](#requirements) · [Install](#install-verify-and-update) · [Features](#features) · [Profiles](#start-with-a-profile) · [Preview and diagnostics](#preview-and-diagnostics) · [Undo](#undo-and-recovery) · [Support](#security-privacy-and-contributions)

<a name="capturas-de-gonix-v110"></a>

## Gonix v1.1.0 screenshots

![Gonix v1.1.0 main menu with settings, applications, and maintenance options](docs/capturas/menu.webp)

[Open the screenshot gallery](https://ggonn-arg.github.io/gonix/#capturas). Screenshots show the released application and may contain text in either language.

<a name="limitaciones-conocidas"></a>

## Requirements

- Windows 11 is the primary target. On Windows 10, some settings are unavailable or have no effect. Check the requirements shown for each setting.
- Use Windows PowerShell 5.1. Applying changes, importing settings, and restoring history require administrator rights. The profile and import previews and diagnostics can run without elevation.
- App installation and updates require WinGet. Work or school policies can override local settings. User-specific settings apply to the account running Gonix, including when elevation uses a different account.

<a name="instalación"></a>

## Install, verify, and update

<a name="opción-1--descargar-y-verificar-la-versión-publicada"></a>

### Download and verify the ZIP

1. Download `gonix.zip` and `gonix.zip.sha256` from the same [v1.1.0 release](https://github.com/ggonn-arg/gonix/releases/tag/v1.1.0).
2. Compare the SHA-256 of the downloaded ZIP with the value in the matching checksum file. If they differ, discard the ZIP and download it again from the release.

   ```powershell
   Get-FileHash -LiteralPath .\gonix.zip -Algorithm SHA256
   ```

3. To verify the build provenance, sign in with GitHub CLI and verify the attestation for the same file and release tag. For a different release, use its exact tag. For the portable WinGet ZIP, use its filename in the attestation command and compare the SHA-256 with the digest GitHub lists for that asset.

   ```powershell
   gh auth login
   gh attestation verify .\gonix.zip --repo ggonn-arg/gonix --signer-workflow ggonn-arg/gonix/.github/workflows/release.yml --source-ref refs/tags/v1.1.0
   ```

4. Extract the verified ZIP, then open `Gonix.bat` and accept the Windows administrator prompt.

<a name="opción-2--desde-powershell"></a>

### Use the PowerShell launcher

[Review the published launcher](https://ggonn-arg.github.io/gonix/win.txt) before running it with administrator rights. The command downloads and executes that script. The launcher downloads the latest stable ZIP, checks its SHA-256, and starts Gonix.

```powershell
irm https://ggonn-arg.github.io/gonix/win.txt | iex
```

To select v1.1.0 and verify provenance before launch, save the reviewed script as `Lanzador.ps1` and run the following from an elevated Windows PowerShell window. The launcher expects GitHub CLI in `Program Files\GitHub CLI` for provenance verification.

```powershell
.\Lanzador.ps1 -ReleaseTag v1.1.0 -VerifyProvenance
```

<a name="opción-3--winget"></a>

### Use WinGet

Check the version in the WinGet source before installing or updating. It can differ from GitHub Releases. Only proceed with installation or update when the package and version you want are available.

```powershell
winget show --id Gonix.Gonix --exact --source winget
winget install --id Gonix.Gonix --exact --source winget
winget upgrade --id Gonix.Gonix --exact --source winget
```

<a name="opción-3--descargar-el-código-fuente"></a>
<a name="opción-4--descargar-el-código-fuente"></a>

### Run the released source

Download the ZIP from the [v1.1.0 tag](https://github.com/ggonn-arg/gonix/tree/v1.1.0), extract it, review the code, and open `Gonix.bat`. Use the tag when you want the code for the released version.

<a name="qué-podés-hacer"></a>
<a name="cómo-se-usan-los-menús"></a>

## Features

| Feature | What v1.1.0 provides |
| --- | --- |
| Windows settings | 45 settings across Privacy, System, Performance, and advanced settings. In the individual settings menu, use `B` to search by name, description, or ID, and `d 3` to inspect setting 3. Check its risk and restart or sign-out requirements before applying it. |
| App management | A catalog of 55 app entries. WinGet can search, install, and update packages. Catalog entries describe the release and their availability can change. Check the exact ID with `winget show --id <ID> --exact --source winget`, replacing `<ID>` with the catalog ID. |
| Preinstalled apps | Review selected installed Windows apps and confirm any removal. To recover an app, check Microsoft Store or Microsoft’s guidance for your Windows version. |
| Startup | Review startup entries in the registry, the user’s Startup folder, and eligible scheduled tasks. Review the scope before changing a machine-wide entry. |
| Maintenance | Clean temporary files and the Recycle Bin, run SFC or DISM, repair network or Windows Update settings, pause or resume updates, or manage supported optional Windows features. These actions have different recovery options. |
| Gaming | Review Windows and hardware settings and driver dates reported by Windows. Gonix includes a per-game GPU preference where applicable. Measure performance separately using the same workload before and after a change. |

<a name="idiomas"></a>

### Application language

The release offers Latin American Spanish and English. Use `L` in the main menu to change the language. Gonix remembers your choice in `%APPDATA%\Gonix\settings.json`.

<a name="perfiles"></a>
<a name="niveles-de-riesgo"></a>

## Start with a profile

| Profile | What to review |
| --- | --- |
| Recommended | Low-risk privacy and usability settings. |
| Gaming | Gaming-related settings in addition to the Recommended profile. |
| Advanced gaming | High-risk power and Core Parking settings, with confirmation and hardware restrictions. |
| Office | Activity history and background or startup behavior. |
| Laptop | Background app settings while retaining hibernation and avoiding a forced high-power plan. |
| Full privacy | Broader privacy changes, including settings that can affect location and other Windows features. |

Start by previewing Recommended. Some settings depend on hardware or Windows features. High-risk power changes can increase heat and power use. Gonix offers to create a Windows restore point before large changes. A restore point is separate from Gonix’s history.

<a name="exportar-e-importar-una-configuración"></a>
<a name="simulación-diagnóstico-y-recuperación"></a>

## Preview and diagnostics

Run these examples from the extracted Gonix directory. `-DryRun` previews a profile or an import. `-Diagnostics` produces a local report. `-Baseline` compares supported readings with a prior report, including sampled CPU and memory values. Review reports before sharing them.

```powershell
.\Gonix.ps1 -DryRun -Profile recomendado
.\Gonix.ps1 -Diagnostics > before.json
.\Gonix.ps1 -Diagnostics -Baseline .\before.json
```

Export creates a configuration file and leaves an existing file in place. Preview an import first. The import applies the listed settings and asks for confirmation. Existing settings outside the file remain active.

```powershell
.\Gonix.ps1 -ExportConfig .\gonix-config.json
.\Gonix.ps1 -DryRun -ImportConfig .\gonix-config.json
.\Gonix.ps1 -ImportConfig .\gonix-config.json
```

<a name="cómo-funciona-deshacer"></a>
## Undo and recovery

- Open **View history and undo changes** to revert a recorded batch. In the individual settings menu, selecting an active setting can restore its saved value. When Gonix offers a Windows default without a saved value, that resets the setting and can replace an earlier customization.
- `.\Gonix.ps1 -RestoreAll` requests confirmation and attempts to undo the saved changes in reverse order. If a change fails, Gonix retains the entries that still need attention.
- Removed preinstalled apps, installed WinGet packages, deleted files, and repairs have separate recovery paths. Use Windows, WinGet, or the app’s original source as appropriate.
- Before uninstalling, review and undo the changes you want to restore. For the extracted ZIP, remove its folder. For a WinGet installation, use `winget uninstall --id Gonix.Gonix --exact`. Gonix keeps its history separately in `%ProgramData%\Gonix`.

<a name="preguntas-frecuentes"></a>

## Troubleshooting

- **A setting has not taken effect.** Open its details with `d N`, replacing `N` with its number. Sign out or restart if the setting requires it.
- **A setting shows `[??]`.** Gonix could not determine its current state. Review the setting and its recorded history before applying or resetting it.
- **WinGet cannot find a package.** Check App Installer and query the exact ID in the desired source before attempting installation.
- **A policy keeps changing.** Check for Windows updates or policies managed by your organization before reapplying a setting.

<a name="estructura-del-proyecto"></a>

## Project layout

`Gonix.ps1` is the main script, `Gonix.bat` opens the console application, and `Lanzador.ps1` handles release downloads. See [`lib/`](lib/) for application modules, [`tweaks/`](tweaks/) and [`profiles/`](profiles/) for settings and profiles, and [`locales/`](locales/) for translations.

<a name="seguridad-y-transparencia"></a>
<a name="aviso-legal"></a>
<a name="autor"></a>

## Security, privacy, and contributions

The application stores operation logs and undo history locally. The launcher contacts GitHub, and WinGet and Windows Update use their respective services. The public site handles website analytics separately. See the [application privacy policy](PRIVACY.md) and the [website privacy policy](https://ggonn-arg.github.io/gonix/privacy/).

- [Security and private vulnerability reporting](SECURITY.md) · [Download verification](#download-and-verify-the-zip)
- [Contributing](CONTRIBUTING.md) · [Report a bug or request a feature](https://github.com/ggonn-arg/gonix/issues/new/choose) · [Code of conduct](CODE_OF_CONDUCT.md)
- [Release notes](CHANGELOG.md) · [Roadmap](ROADMAP.md) · [Measurement protocol](BENCHMARKS.md)
- [Browse the released code and catalogs](https://github.com/ggonn-arg/gonix/tree/v1.1.0) · [MIT License](LICENSE)

Gonix is maintained by [ggonn-arg](https://github.com/ggonn-arg).

<a name="apoyar-gonix"></a>

## Support Gonix

If Gonix is useful to you, you can support its development on [Ko-fi](https://ko-fi.com/gonix) or [Ceneka](https://ceneka.net/gonnsttar). Donations are voluntary, and every feature is available free of charge.
