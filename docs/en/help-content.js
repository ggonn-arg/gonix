'use strict';

// English copy and keywords for the shared help engine. Keys match docs/chat.js.
window.gonixEnglishHelp = {
  'release-error': {
    label: 'Download error', match: /\b(403|404|429|checksum|hash mismatch|download failed|failed to download)\b/,
    text: 'This error points to a download or package verification problem.',
    steps: ['Make sure the latest GitHub release includes gonix.zip and gonix.zip.sha256.', 'If the SHA-256 differs, close Gonix and download the package again. Keep the verification step enabled.', 'If the problem continues, note the error code and the step where it happened.'],
    links: ['View the latest release', 'Report the error']
  },
  zip: {
    label: 'Run from the ZIP', match: /\b(zip|gonix bat|local file|without the command)\b/,
    text: 'You can run Gonix from a local copy.',
    steps: ['Download gonix.zip from the latest GitHub release.', 'Extract the entire ZIP into a folder.', 'Run Gonix.bat from that folder and accept the administrator prompt.'],
    links: ['Download on GitHub']
  },
  'undo-apps': {
    label: 'Recover a removed app', match: /\b(reinstall|recover|restore|removed|uninstalled)\b.*\b(apps?|bloatware)\b|\bapps?\b.*\b(removed|uninstalled|recover|reinstall)\b/,
    text: 'Reinstall removed preinstalled apps from Microsoft Store if they are available. The history restores supported tweaks. If you only disabled an app at startup, re-enable it under Manage startup programs.'
  },
  'undo-problem': {
    label: 'Something broke after a tweak', match: /\b(after|since)\b.*\b(tweak|profile|change)\b|\b(broke|problem|error)\b.*\b(tweak|profile)\b/,
    text: 'If a problem started after a tweak, identify which change you need to undo.',
    steps: ['Open View history and undo changes and locate the matching batch.', 'To undo a single active tweak, select it again in Choose tweaks manually. Gonix restores the previous value when it has a history record.', 'Restart or sign out if Gonix asks you to, then check whether the problem continues.']
  },
  shell: {
    label: 'PowerShell does not recognize the command', match: /\b(cmd|command prompt)\b|\b(irm|iex)\b.*\b(not recognized|unknown)\b|not recognized.*\b(irm|iex)\b/,
    text: 'Close Command Prompt and open Windows PowerShell using Run as administrator. Paste the command there. Run $PSVersionTable.PSVersion to check that you have version 5.1.'
  },
  'winget-repair': {
    label: 'WinGet is missing or fails', match: /\b(winget|app installer)\b.*\b(missing|not found|not working|error|repair|update)\b|\b(repair|missing|update|install)\b.*\b(winget|app installer)\b/,
    text: 'Open Manage applications → Programs and updates → WinGet recovery help. Update App Installer from Microsoft Store. If WinGet opens but finds no packages, try refreshing its sources.'
  },
  export: {
    label: 'Export or import tweaks', match: /\b(export\w*|import\w*|config file|move settings)\b/,
    text: 'From the extracted ZIP folder, use -ExportConfig to save your settings or -ImportConfig to preview and apply them elsewhere. Import keeps active tweaks omitted from the file.'
  },
  advanced: {
    label: 'Advanced Gaming', match: /\b(advanced gaming|core parking|ultimate performance|ryzen x3d|high risk)\b/,
    text: 'Advanced Gaming includes tweaks that may increase power use and temperature. Gonix asks for explicit confirmation and offers a restore point. Ultimate Performance and the Core Parking tweak are skipped on laptops and dual-CCD Ryzen X3D systems.'
  },
  gaming: {
    label: 'Gaming and FPS', match: /\b(fps|gaming|game mode|hags|frame ?time|frame rate)\b/,
    text: 'Start with the Gaming profile and review its tweaks before confirming. Use View game recommendations to see suggestions for your PC. Gonix does not measure or guarantee FPS. When testing, compare the same scene with the same settings before and after.'
  },
  notebook: {
    label: 'Laptop profile', match: /\b(laptop|notebook|battery|hibernation)\b/,
    text: 'The Laptop profile limits some background apps while preserving hibernation and the power plan. Some Microsoft Store apps may stop showing notifications. Review the list before applying it.'
  },
  office: {
    label: 'Office profile', match: /\b(office profile|office|work profile)\b/,
    text: 'The Office profile adds activity history and background process tweaks for work PCs. Open Apply a profile and review its contents before confirming.'
  },
  privacy: {
    label: 'Privacy tweaks', match: /\b(privacy|telemetry|tracking|advertising|location|defender|firewall|bitlocker)\b/,
    text: 'Start with Recommended to reduce tracking and suggestions, or review the Privacy category under Choose tweaks manually. Maximum Privacy can affect features such as location. Gonix leaves Defender, the firewall, and BitLocker enabled as configured.'
  },
  restart: {
    label: 'Restart or sign out', match: /\b(restart|reboot|sign out|log out)\b/,
    text: 'Gonix tells you when a tweak requires a restart or sign-out. You can check its details before applying it.'
  },
  details: {
    label: 'View tweak details', match: /\b(details?|current value|registry|low risk|medium risk)\b|what (does|changes).*\btweak\b/,
    text: 'In Choose tweaks manually, enter d 3 to inspect tweak number 3. Replace 3 with the number you want to check. The details show the setting and its risk level.'
  },
  startup: {
    label: 'Startup programs', match: /\b(startup|auto start|starts automatically|launches automatically)\b/,
    text: 'Open Manage applications → Manage startup programs. Select an entry number to enable or disable it, or enter d 2 to inspect entry 2. This controls automatic startup.'
  },
  updates: {
    label: 'Pause Windows Update', match: /\b(windows update|pause updates|resume updates|windows patches)\b/,
    text: 'Open Configure Windows updates to pause updates for 7, 14, or 35 days or resume them early. The pause expires automatically.'
  },
  'restore-point': {
    label: 'Create a restore point', match: /\b(restore point|system protection)\b/,
    text: 'Choose Create a restore point from the main menu. This is a Windows feature. View history and undo changes restores the individual tweaks recorded by Gonix.'
  },
  'undo-external': {
    label: 'A tweak was already active', match: /\b(already (on|enabled|active)|no (history|record)|without history)\b/,
    text: 'If Gonix never saved the original value, it can only offer the Windows default for tweaks that support it. That cannot recover your earlier custom settings.'
  },
  'undo-one': {
    label: 'Undo one tweak', match: /(?=.*\b(undo|revert|restore)\b)(?=.*\b(one|single|individual)\b)(?=.*\btweaks?\b)/,
    text: 'Open Choose tweaks manually and select the active tweak again. If Gonix saved the original value, it restores that value and keeps the other changes in the batch.'
  },
  undo: {
    label: 'Undo changes', match: /\b(undo|revert|history|restore|backup|batch|roll back)\b/,
    text: 'Open View history and undo changes, then choose the batch you want to revert. Cleanup, repairs, and installing or uninstalling apps are outside the undo history.'
  },
  apps: {
    label: 'Apps and WinGet', match: /\b(winget|apps?|applications?|programs?|uninstall|debloat|bloatware)\b/,
    text: 'Open Manage applications → Programs and updates. Choose a category to install an app, or select Check for updates to see what WinGet can update.'
  },
  'apply-one': {
    label: 'Apply one tweak', match: /\b(apply|choose|enable|individual|manual)\b.*\btweaks?\b/,
    text: 'Open Choose tweaks manually, select a category, and enter the tweak number. Enter d followed by the number to review the details first.'
  },
  profiles: {
    label: 'Choose a profile', match: /\b(profiles?|preset|recommended|beginner|first time)\b/,
    text: 'Start with Recommended if you are new to Gonix. It includes low-risk changes such as showing file extensions and reducing suggestions. Open Apply a profile to preview the changes before confirming.'
  },
  maintenance: {
    label: 'Clean up or repair Windows', match: /\b(clean\w*|repair\w*|temporary files|network|maintenance|sfc|dism)\b/,
    text: 'Open Clean up and repair Windows to remove temporary files, check system files, or repair the network. Cleanup and repairs are outside the undo history.'
  },
  security: {
    label: 'Source code and safety', match: /\b(safe|security|virus|sha|hash|github|source code|signed|signature)\b/,
    text: 'The source code is public. The command runs the GitHub Pages launcher, which checks the ZIP’s SHA-256 before opening it. You can review the launcher and code before running the command.',
    links: ['Inspect the launcher', 'View the source code']
  },
  help: {
    label: 'Gonix does not open', match: /\b(error|denied|blocked|uac)\b|\b(wont|won t|cannot|can t|does not)\b.*\b(open|run|start|install)\b/,
    text: 'When does it fail? If PowerShell shows an error after you paste the command, enter the first line here. If Gonix closes after an administrator prompt, tell me whether you accepted it and what message appeared.'
  },
  permissions: {
    label: 'Administrator permissions', match: /\b(permissions?|admin\w*|elevation|elevated)\b/,
    text: 'Gonix needs administrator permissions to change system settings. Open Windows PowerShell using Run as administrator, accept the Windows prompt, and then paste the command.'
  },
  'unsupported-windows': {
    label: 'Windows 7, 8, or other systems', match: /\b(windows [78]|win [78]|linux|macos|mac os|ubuntu)\b/,
    text: 'Gonix documents support for Windows 11 and Windows 10. Some tweaks are available only on Windows 11.'
  },
  'update-gonix': {
    label: 'Update Gonix', match: /\b(update|upgrade|latest version|new release)\b.*\bgonix\b|\bgonix\b.*\b(update|upgrade|latest version)\b/,
    text: 'The website command checks for the latest stable release each time. If you use an extracted copy, download the latest ZIP and open it from a new folder.',
    links: ['Latest stable release']
  },
  windows: {
    label: 'Supported Windows versions', match: /\b(compatib\w*|requirement\w*|windows (10|11)|win (10|11)|powershell 5 1)\b/,
    text: 'Gonix is designed for Windows 11. Some tweaks may be unavailable on Windows 10. Run the launcher from Windows PowerShell 5.1 with administrator permissions.'
  },
  install: {
    label: 'How to run Gonix', match: /\b(install\w*|open|run|download|command|launcher|irm|iex|getting started)\b/,
    text: 'Open Gonix in three steps.',
    steps: ['Find Windows PowerShell in Start and choose Run as administrator.', 'Accept the Windows prompt.', 'Paste the command below and press Enter.']
  },
  intro: {
    label: 'What Gonix does', match: /^(hello|hi|hey|gonix|help)$|what (does gonix do|is gonix)/,
    text: 'Gonix brings together Windows tweaks, profiles, WinGet app management, and maintenance tools. Ask how to open it or which profile to try.'
  }
};
