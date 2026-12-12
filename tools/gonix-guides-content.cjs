'use strict';

const release = 'https://github.com/ggonn-arg/gonix/releases/tag/v1.1.0';
const repo = 'https://github.com/ggonn-arg/gonix';
const v110Tree = 'https://github.com/ggonn-arg/gonix/tree/v1.1.0';
const docs = {
  hash: 'https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.utility/get-filehash?view=powershell-5.1',
  standard: 'https://csrc.nist.gov/pubs/fips/180-4/upd1/final',
  attestation: 'https://docs.github.com/en/actions/how-tos/secure-your-work/use-artifact-attestations/use-artifact-attestations',
  removeAppx: 'https://learn.microsoft.com/en-us/powershell/module/appx/remove-appxpackage',
  removeProvisioned: 'https://learn.microsoft.com/en-us/powershell/module/dism/remove-appxprovisionedpackage',
  winget: 'https://learn.microsoft.com/en-us/windows/package-manager/winget/',
  checkpoint: 'https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.management/checkpoint-computer',
  systemRestore: 'https://support.microsoft.com/en-us/windows/system-restore-a5ae3ed9-07c4-fd5f-37ee-09946e783e99',
  recoveryOptions: 'https://support.microsoft.com/en-us/windows/recovery-options-in-windows-31ce2444-7de3-818c-d626-e3b5a3024da5',
  storeFix: 'https://support.microsoft.com/en-gb/accounts-billing/fix-problems-with-apps-from-microsoft-store',
  gamingPerf: 'https://support.microsoft.com/en-us/windows/security/windows-security/device-security-in-the-windows-security-app',
  coreParking: 'https://learn.microsoft.com/en-us/windows-hardware/customize/power-settings/options-for-core-parking-cpmincores',
  tcpOptions: 'https://learn.microsoft.com/en-us/windows/win32/winsock/ipproto-tcp-socket-options',
  scheduling: 'https://learn.microsoft.com/en-us/windows/win32/procthread/scheduling-priorities',
  diagDataOrg: 'https://learn.microsoft.com/en-us/windows/privacy/configure-windows-diagnostic-data-in-your-organization',
  diagPrivacy: 'https://support.microsoft.com/en-us/windows/diagnostics-feedback-and-privacy-in-windows-28808a2b-a31b-dd73-dcd3-4559a5199319',
  wingetSearch: 'https://learn.microsoft.com/en-us/windows/package-manager/winget/search',
  wingetInstall: 'https://learn.microsoft.com/en-us/windows/package-manager/winget/install',
  wingetUpgrade: 'https://learn.microsoft.com/en-us/windows/package-manager/winget/upgrade',
  wingetUninstall: 'https://learn.microsoft.com/en-us/windows/package-manager/winget/uninstall',
  wingetShow: 'https://learn.microsoft.com/en-us/windows/package-manager/winget/show'
};
const hashes = {
  standard: '35c6d48427e446a43204a5c7872bd8b428936ed1ac47d7d72413200a16775a79',
  portable: '02b550d7a6c6f1eb2a240762d58ec1f2413d9771e03ca790a968b07863073246'
};
const checkZip = String.raw`
$line = (Get-Content -LiteralPath '.\gonix.zip.sha256' -Raw -ErrorAction Stop).Trim()
$expected = [regex]::Match($line, '\A([0-9A-Fa-f]{64})\s+\*?gonix\.zip\z')

if (-not $expected.Success) {
    throw 'Invalid checksum file for gonix.zip.'
}

$actual = (Get-FileHash -LiteralPath '.\gonix.zip' -Algorithm SHA256 -ErrorAction Stop).Hash
[pscustomobject]@{
    Expected = $expected.Groups[1].Value
    Actual   = $actual
    Match    = ($actual -ieq $expected.Groups[1].Value)
}
`.trim();
const checkPortable = String.raw`Get-FileHash -LiteralPath '.\gonix-winget.zip' -Algorithm SHA256`;
const code = (value) => '<pre><code>' + value.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;') + '</code></pre>';
const references = {
  en: [
    [docs.hash, 'Microsoft Learn · Get-FileHash in Windows PowerShell 5.1'],
    [docs.standard, 'NIST · FIPS 180-4 Secure Hash Standard'],
    [release, 'GitHub · Gonix v1.1.0 release files'],
    [docs.attestation, 'GitHub Docs · Artifact attestations and build provenance']
  ],
  es: [
    [docs.hash, 'Microsoft Learn · Get-FileHash en Windows PowerShell 5.1'],
    [docs.standard, 'NIST · FIPS 180-4, estándar de funciones hash seguras'],
    [release, 'GitHub · Archivos de Gonix v1.1.0'],
    [docs.attestation, 'GitHub Docs · Certificaciones de artefactos y procedencia']
  ]
};

const languages = {
  en: {
    lang: 'en', locale: 'en_US', home: '', library: 'guides/', guide: 'guide/', privacy: 'privacy/',
    libraryTitle: 'Gonix technical guides',
    libraryDescription: 'Explore Gonix technical guides for Windows 11: verified downloads, debloating, reversible tweaks, gaming, WinGet, privacy, profiles, automation, software security, recovery, architecture and optimization risks.',
    libraryIntro: 'Check downloads, understand what each change does, and learn how Gonix v1.1.0 works before modifying Windows.',
    articles: 'Available guides', general: 'Gonix user guide', libraryLink: 'Technical guides',
    skip: 'Skip to content', nav: 'Main navigation', language: 'Language', breadcrumbs: 'Breadcrumb',
    privacyLink: 'Privacy policy', homeLink: 'Back to Gonix', contents: 'In this guide',
    analytics: 'Analytics preferences', consent: 'Choose whether to share usage statistics for this page with Google Analytics.',
    accept: 'Accept analytics', reject: 'Reject analytics', sources: 'Official references',
    reviewed: 'Last reviewed', by: 'By'
  },
  es: {
    lang: 'es-AR', locale: 'es_AR', home: 'es/', library: 'es/guias/', guide: 'es/guia/', privacy: 'es/privacidad/',
    libraryTitle: 'Guías técnicas de Gonix',
    libraryDescription: 'Consultá las guías técnicas de Gonix para Windows 11: descargas verificadas, debloat, ajustes reversibles, gaming, WinGet, privacidad, perfiles, automatización, seguridad del software, recuperación, arquitectura y riesgos de optimización.',
    libraryIntro: 'Comprobá tus descargas, entendé qué hace cada cambio y conocé cómo funciona Gonix v1.1.0 antes de modificar Windows.',
    articles: 'Guías disponibles', general: 'Guía de uso de Gonix', libraryLink: 'Guías técnicas',
    skip: 'Ir al contenido', nav: 'Menú principal', language: 'Idioma', breadcrumbs: 'Ruta de navegación',
    privacyLink: 'Política de privacidad', homeLink: 'Volver a Gonix', contents: 'En esta guía',
    analytics: 'Preferencias de estadísticas', consent: 'Elegí si querés compartir estadísticas de uso de esta página con Google Analytics.',
    accept: 'Aceptar estadísticas', reject: 'Rechazar estadísticas', sources: 'Referencias oficiales',
    reviewed: 'Última revisión', by: 'Por'
  }
};

const articles = [{
  reviewed: '2026-12-12',
  references,
  en: {
    slug: 'verify-download-sha256',
    title: 'How to verify Gonix downloads with SHA-256',
    description: 'Use Windows PowerShell 5.1 to check the SHA-256 of gonix.zip and the portable WinGet ZIP, compare with GitHub, and handle mismatches.',
    intro: 'Before extracting Gonix or running it as administrator, check the ZIP against the SHA-256 published for that exact file and release.',
    sections: [
      ['what-is-sha256', 'What SHA-256 tells you', '<p>SHA-256 produces a 256-bit digest of a file’s bytes, usually shown as 64 hexadecimal characters. A changed or incomplete download normally produces a different digest. A match with a trusted reference is strong evidence that you have the expected bytes.</p>'],
      ['official-download', 'Find the official files', '<p>Start at the <a href="' + repo + '">ggonn-arg/gonix repository on GitHub</a> and open <a href="' + release + '">Releases → v1.1.0</a>. Verify the repository owner, project name, and release tag. Use the assets under that tag. GitHub’s automatically generated source archives are separate downloads.</p><ul><li>The <strong>standard ZIP</strong>, <code>gonix.zip</code>, is the regular package. Download it and <code>gonix.zip.sha256</code> from the same release into the same folder.</li><li>The <strong>portable WinGet ZIP</strong>, <code>gonix-winget.zip</code>, is the archive prepared for the portable WinGet package. For v1.1.0, use the digest GitHub displays beside that asset. The standard checksum file applies only to <code>gonix.zip</code>.</li></ul>'],
      ['compare-hashes', 'Compare the hashes in PowerShell', '<p>Open Windows PowerShell 5.1 in the download folder. Administrator rights are unnecessary. Keep the original filenames and leave the ZIP closed while checking it.</p>' + code(checkZip) + '<p>Continue only when <code>Match</code> is <code>True</code>. The script reads the <em>contents</em> of <code>gonix.zip.sha256</code> and compares its full digest with the digest of the ZIP. Hexadecimal letter case is irrelevant. A SHA-256 calculation on the checksum file itself describes that text file.</p><p>For the portable ZIP, run the following command and compare all 64 hexadecimal characters with the digest beside <code>gonix-winget.zip</code> in GitHub’s asset list.</p>' + code(checkPortable)],
      ['release-hashes', 'Verified v1.1.0 digests', '<p>On December 12, 2026, the Gonix project downloaded both ZIPs and the standard checksum file from the release. Both calculated digests matched the GitHub asset list. The standard ZIP also matched the value inside the checksum file. The archives were kept closed during this check.</p><dl><dt><code>gonix.zip</code></dt><dd>' + code(hashes.standard) + '</dd><dt><code>gonix-winget.zip</code></dt><dd>' + code(hashes.portable) + '</dd></dl><p>For another release, use its own assets and digests.</p>'],
      ['mismatch', 'If the values differ', '<p>Stop before extracting or running the file. Confirm the filename, package type, and tag. Check that the browser did not rename the file or save an error page. Download a fresh copy from the official release and compare again. If the mismatch persists, report the tag, asset name, and observed digest in <a href="' + repo + '/issues">Gonix issues</a>.</p>'],
      ['what-a-match-means', 'Integrity, authenticity, provenance, and antivirus', '<ul><li><strong>Integrity</strong> checks whether the digest matches the reference for the same file. If an attacker replaces both the file and the reference, the two can still match.</li><li><strong>Authenticity</strong> concerns who supplied the file and digest. Begin at the official repository and confirm the release and asset.</li><li>For <strong>provenance</strong>, a verified GitHub attestation links the artifact to its build workflow and repository. Follow the verification steps for the exact asset and tag in the <a href="' + repo + '/blob/main/README.md#download-and-verify-the-zip">Gonix README</a>.</li><li>An <strong>antivirus</strong> scan checks the exact file with the engines available at the time. A clean result does not guarantee safety.</li></ul><p>On December 12, 2026, the public VirusTotal report for the standard <code>gonix.zip</code> from v1.1.0 showed <strong>0 detections out of 65 security vendors</strong>. The report indicated that its last analysis was four days earlier. Its SHA-256 matches the verified release asset: <code>35c6d48427e446a43204a5c7872bd8b428936ed1ac47d7d72413200a16775a79</code>.</p><p><a href="https://www.virustotal.com/gui/file/35c6d48427e446a43204a5c7872bd8b428936ed1ac47d7d72413200a16775a79">View the VirusTotal report for gonix.zip</a>. This is a historical observation, not a guarantee of safety or a result for the portable WinGet ZIP or future releases.</p>'],
      ['before-running', 'Before granting administrator rights', '<p>Review the <a href="https://ggonn-arg.github.io/gonix/win.txt">PowerShell launcher</a> and the exact script or batch file you intend to run. Keep Windows protection enabled, close unexpected permission prompts, and back up important data before applying settings. Use an isolated VM or a restore point if you want to evaluate changes you may need to reverse.</p>']
    ]
  },
  es: {
    slug: 'verificar-descarga-sha256',
    title: 'Cómo verificar las descargas de Gonix con SHA-256',
    description: 'Comprobá el SHA-256 de gonix.zip y del ZIP portable de WinGet con Windows PowerShell 5.1, comparalo con GitHub y resolvé diferencias.',
    intro: 'Antes de extraer Gonix o ejecutarlo como administrador, comprobá el ZIP contra el SHA-256 publicado para ese archivo y esa versión.',
    sections: [
      ['what-is-sha256', 'Qué indica SHA-256', '<p>SHA-256 calcula un resumen de 256 bits a partir de los bytes de un archivo. Suele mostrarse como 64 caracteres hexadecimales. Una descarga alterada o incompleta normalmente produce otro resumen. Si coincide con una referencia de confianza, tenés evidencia sólida de que los bytes son los esperados.</p>'],
      ['official-download', 'Encontrá los archivos oficiales', '<p>Entrá al <a href="' + repo + '">repositorio ggonn-arg/gonix en GitHub</a> y abrí <a href="' + release + '">Releases → v1.1.0</a>. Confirmá el propietario, el nombre del proyecto y el tag. Usá los archivos publicados bajo ese tag. Los ZIP de código fuente que GitHub genera en forma automática son descargas separadas.</p><ul><li>El <strong>ZIP estándar</strong>, <code>gonix.zip</code>, es el paquete habitual. Descargalo junto a <code>gonix.zip.sha256</code> del mismo release y guardalos en la misma carpeta.</li><li>El <strong>ZIP portable de WinGet</strong>, <code>gonix-winget.zip</code>, es el archivo preparado para el paquete portable de WinGet. Para v1.1.0 usá el SHA-256 que GitHub muestra junto a ese archivo. La suma del ZIP estándar corresponde únicamente a <code>gonix.zip</code>.</li></ul>'],
      ['compare-hashes', 'Compará los hashes en PowerShell', '<p>Abrí Windows PowerShell 5.1 en la carpeta de descargas. No necesitás permisos de administrador. Conservá los nombres originales y dejá el ZIP cerrado durante la comprobación.</p>' + code(checkZip) + '<p>Continuá solo si <code>Match</code> muestra <code>True</code>. El script lee el <em>contenido</em> de <code>gonix.zip.sha256</code> y compara ese valor completo con el SHA-256 del ZIP. Las mayúsculas y minúsculas hexadecimales son equivalentes. Calcular el SHA-256 del archivo de suma da el resumen de ese archivo de texto.</p><p>Para el ZIP portable, ejecutá el siguiente comando y compará los 64 caracteres hexadecimales con el valor publicado al lado de <code>gonix-winget.zip</code> en la lista de GitHub.</p>' + code(checkPortable)],
      ['release-hashes', 'Hashes comprobados de v1.1.0', '<p>El 12 de diciembre de 2026, el proyecto Gonix descargó los dos ZIP y el archivo de suma estándar desde el release. Los dos resultados coincidieron con los publicados en la lista de GitHub. El ZIP estándar también coincidió con el valor dentro del archivo de suma. Los ZIP se mantuvieron cerrados durante la comprobación.</p><dl><dt><code>gonix.zip</code></dt><dd>' + code(hashes.standard) + '</dd><dt><code>gonix-winget.zip</code></dt><dd>' + code(hashes.portable) + '</dd></dl><p>Para otra versión, usá sus propios archivos y hashes.</p>'],
      ['mismatch', 'Si los valores no coinciden', '<p>Frená antes de extraer o ejecutar el archivo. Confirmá el nombre, el tipo de paquete y el tag. Revisá que el navegador no haya renombrado el archivo ni guardado una página de error. Volvé a descargarlo del release oficial y repetí la comparación. Si persiste la diferencia, informá el tag, el nombre del archivo y el hash obtenido en <a href="' + repo + '/issues">Gonix issues</a>.</p>'],
      ['what-a-match-means', 'Integridad, autenticidad, procedencia y antivirus', '<ul><li>Para comprobar la <strong>integridad</strong>, verificá que el resumen coincida con la referencia de ese mismo archivo. Si alguien reemplaza tanto el archivo como la referencia, aún pueden coincidir.</li><li>Para comprobar la <strong>autenticidad</strong>, revisá quién distribuyó el archivo y publicó el hash. Empezá por el repositorio oficial y confirmá el release y el archivo.</li><li>Para verificar la <strong>procedencia</strong>, una certificación de GitHub vincula el paquete con su workflow de compilación y su repositorio. Seguí los pasos para el archivo y el tag exactos en el <a href="' + repo + '/blob/main/README.es.md#opción-1--descargar-y-verificar-la-versión-publicada">README de Gonix</a>.</li><li>El análisis <strong>antivirus</strong> comprueba ese archivo con los motores disponibles en ese momento. Un resultado sin detecciones no garantiza la seguridad.</li></ul><p>El 12 de diciembre de 2026, el informe público de VirusTotal para el <code>gonix.zip</code> estándar de v1.1.0 mostraba <strong>0 detecciones de 65 proveedores de seguridad</strong>. El informe indicaba que su último análisis había sido cuatro días antes. Su SHA-256 coincide con el archivo verificado del release: <code>35c6d48427e446a43204a5c7872bd8b428936ed1ac47d7d72413200a16775a79</code>.</p><p><a href="https://www.virustotal.com/gui/file/35c6d48427e446a43204a5c7872bd8b428936ed1ac47d7d72413200a16775a79">Ver el informe de VirusTotal de gonix.zip</a>. Es una observación histórica, no una garantía de seguridad ni un resultado aplicable al ZIP portable de WinGet o a futuras versiones.</p>'],
      ['before-running', 'Antes de conceder permisos de administrador', '<p>Revisá el <a href="https://ggonn-arg.github.io/gonix/win.txt">lanzador de PowerShell</a> y el script o archivo por lotes que pensás usar. Mantené activa la protección de Windows, cerrá cualquier solicitud de permisos inesperada y respaldá los datos importantes antes de aplicar ajustes. Podés usar una VM aislada o un punto de restauración si querés evaluar cambios que tal vez necesites deshacer.</p>']
    ]
  }
},
{
  reviewed: '2026-12-12',
  references: {
    en: [
      [docs.removeAppx, 'Microsoft Learn · Remove-AppxPackage (Appx module)'],
      [docs.removeProvisioned, 'Microsoft Learn · Remove-AppxProvisionedPackage (DISM module)'],
      [docs.winget, 'Microsoft Learn · Windows Package Manager (WinGet)'],
      [v110Tree, 'GitHub · Gonix v1.1.0 source and README']
    ],
    es: [
      [docs.removeAppx, 'Microsoft Learn · Remove-AppxPackage (módulo Appx)'],
      [docs.removeProvisioned, 'Microsoft Learn · Remove-AppxProvisionedPackage (módulo DISM)'],
      [docs.winget, 'Microsoft Learn · Administrador de paquetes de Windows (WinGet)'],
      [v110Tree, 'GitHub · Código fuente y README de Gonix v1.1.0']
    ]
  },
  en: {
    slug: 'what-is-a-windows-debloater',
    title: 'What is a Windows debloater?',
    description: 'Understand what a Windows debloater removes and adjusts, how it differs from built-in Windows controls, and how Gonix v1.1.0 separates apps, tweaks, and maintenance.',
    intro: 'A Windows debloater helps you remove selected preinstalled applications and review system or privacy defaults from one place instead of repeating dozens of manual steps.',
    sections: [
      ['definition', 'What a Windows debloater does', '<p>On a fresh Windows installation, “bloatware” usually refers to preinstalled consumer apps, promotional shortcuts, background suggestions, or telemetry and startup defaults you never asked for. A Windows debloater is a script or utility that lets you remove chosen apps and adjust those defaults in a structured way.</p><p>In practice, reliable tools keep three areas separate because each has a different recovery path:</p><ul><li><strong>App removal:</strong> uninstalling selected preinstalled Microsoft Store or inbox packages.</li><li><strong>System and privacy tweaks:</strong> changing registry-backed policies, startup behavior, or Windows features.</li><li><strong>Maintenance:</strong> clearing temporary files, checking system integrity, or repairing Windows Update and network components.</li></ul>'],
      ['types-of-changes', 'Common changes these tools make', '<p>Most Windows 11 debloaters combine PowerShell commands and Windows configuration APIs:</p><ul><li><strong>Installed packages:</strong> tools call <code>Remove-AppxPackage</code> to uninstall an app package for the current user or all existing users, and <code>Remove-AppxProvisionedPackage</code> to stop Windows from provisioning that app again when new user accounts are created.</li><li><strong>Privacy and interface options:</strong> disabling advertising IDs, suggested content, widgets, background activity, or Copilot and Recall toggles where supported by your Windows build.</li><li><strong>Startup and performance settings:</strong> inspecting registry <code>Run</code> keys, Startup folders, scheduled tasks, power plans, or advanced network and CPU parameters.</li></ul>'],
      ['built-in-vs-scripts', 'Built-in Windows controls vs. debloaters', '<p>Windows 11 already includes native ways to uninstall individual apps under <strong>Settings → Apps → Installed apps</strong>, disable startup items, and adjust privacy switches. For desktop software, Microsoft provides <code>winget</code> through App Installer.</p><p>A debloater does not replace those controls; it brings repetitive checks together, exposes registry-backed policies that lack a quick toggle in Settings, and lets you inspect or export a repeatable setup. The trade-off is scope: running a broad script without reviewing each item can disable features you still rely on.</p>'],
      ['how-gonix-approaches-it', 'How Gonix v1.1.0 approaches debloating', '<p>Gonix v1.1.0 is a free, MIT-licensed Windows PowerShell 5.1 tool designed for Windows 11. Rather than forcing an all-or-nothing preset, it separates its scope into clear menus and read-only previews:</p><ul><li><strong>17 curated preinstalled apps:</strong> listed so you choose and confirm each removal individually, with explicit warnings for packages such as Xbox and Xbox Game Bar.</li><li><strong>45 Windows settings across 6 profiles:</strong> starting from the low-risk <strong>Recommended</strong> profile, with separate labels for risk level and restart or sign-out requirements.</li><li><strong>55 WinGet catalog entries, startup inspection, and maintenance:</strong> keeping package management, disk cleanup, and SFC/DISM or network repairs clearly separated from registry tweaks.</li><li><strong>Preview and local undo history:</strong> <code>.\\Gonix.ps1 -DryRun -Profile recomendado</code> previews changes without elevation, while applied tweaks are recorded locally in <code>%ProgramData%\\Gonix</code> and can be preceded by a Windows restore point.</li></ul>'],
      ['risks-and-limits', 'Risks, limits, and realistic expectations', '<p>Debloating is not a magic FPS button. Real performance differences depend on your hardware, thermal limits, and what was actually running in the background; meaningful comparisons require measuring the same workload before and after a change.</p><ul><li><strong>Feature dependencies:</strong> removing Store or Xbox packages can break Game Pass sign-in or Game Bar recording.</li><li><strong>Windows updates and organization policies:</strong> Windows feature updates can reintroduce defaults, and work or school policies take precedence over local registry changes.</li><li><strong>Different recovery paths:</strong> registry tweaks recorded by Gonix can be undone from its history, whereas removed apps, cleared temporary files, and system repairs rely on Microsoft Store, WinGet, or Windows recovery tools.</li></ul>'],
      ['next-steps', 'Start with verification before making changes', '<p>Before running any debloater with administrator rights, verify the files you downloaded and review what the tool changes. Continue with <a href="../verify-download-sha256/" data-track-doc>how to verify Gonix downloads with SHA-256</a>, <a href="../how-to-safely-debloat-windows-11/" data-track-doc>how to safely debloat Windows 11</a>, and the <a href="../../guide/" data-track-doc>Gonix user guide</a>.</p>']
    ]
  },
  es: {
    slug: 'que-es-un-windows-debloater',
    title: 'Qué es un Windows debloater',
    description: 'Entendé qué quita y qué ajusta un Windows debloater, en qué se diferencia de las opciones integradas de Windows y cómo separa Gonix v1.1.0 apps, ajustes y mantenimiento.',
    intro: 'Un Windows debloater reúne en un solo lugar la desinstalación selectiva de apps preinstaladas y la revisión de ajustes de sistema o privacidad para no repetir decenas de pasos manuales.',
    sections: [
      ['definition', 'Qué hace un Windows debloater', '<p>En una instalación nueva de Windows, suele llamarse “bloatware” a las aplicaciones preinstaladas que no usás, accesos promocionales, sugerencias o valores predeterminados de telemetría e inicio. Un Windows debloater es un script o herramienta que permite quitar aplicaciones elegidas y revisar esos ajustes de forma ordenada.</p><p>Las herramientas prudentes separan tres ámbitos porque cada uno tiene un modo distinto de recuperación:</p><ul><li><strong>Eliminación de aplicaciones:</strong> desinstalar paquetes preinstalados de Microsoft Store o integrados en el sistema.</li><li><strong>Ajustes de sistema y privacidad:</strong> modificar políticas del registro, comportamiento al iniciar o funciones opcionales de Windows.</li><li><strong>Mantenimiento:</strong> limpiar archivos temporales, comprobar archivos del sistema o reparar componentes de Windows Update y red.</li></ul>'],
      ['types-of-changes', 'Cambios habituales que realizan estas herramientas', '<p>La mayoría de los debloaters para Windows 11 combinan comandos de PowerShell y mecanismos propios del sistema:</p><ul><li><strong>Paquetes instalados:</strong> usan <code>Remove-AppxPackage</code> para quitar una aplicación en la cuenta actual o en todos los usuarios existentes, y <code>Remove-AppxProvisionedPackage</code> para evitar que Windows vuelva a aprovisionarla cuando se cree una cuenta nueva.</li><li><strong>Privacidad e interfaz:</strong> desactivar identificador de publicidad, contenido sugerido, widgets, actividad en segundo plano o controles de Copilot y Recall cuando tu compilación de Windows los admite.</li><li><strong>Inicio y rendimiento:</strong> revisar claves <code>Run</code> del registro, carpetas de inicio, tareas programadas, planes de energía o parámetros avanzados de red y procesador.</li></ul>'],
      ['built-in-vs-scripts', 'Controles integrados de Windows frente a debloaters', '<p>Windows 11 ya permite desinstalar aplicaciones una por una desde <strong>Configuración → Aplicaciones → Aplicaciones instaladas</strong>, controlar programas de inicio y ajustar opciones de privacidad. Para software de escritorio, Microsoft ofrece <code>winget</code> mediante App Installer.</p><p>Un debloater no reemplaza esas herramientas: agrupa comprobaciones repetitivas, expone políticas del registro que no tienen un interruptor directo en Configuración y permite exportar o repetir una configuración revisada. El riesgo aparece si se ejecuta un script amplio sin revisar qué afecta cada cambio.</p>'],
      ['how-gonix-approaches-it', 'Cómo aborda el debloat Gonix v1.1.0', '<p>Gonix v1.1.0 es una herramienta gratuita y de código abierto bajo licencia MIT, escrita en Windows PowerShell 5.1 para Windows 11. En lugar de aplicar un bloque cerrado a ciegas, separa menús y vistas previas:</p><ul><li><strong>17 apps preinstaladas seleccionadas:</strong> se muestran para que elijas y confirmes cada eliminación, con avisos explícitos en paquetes como Xbox y Xbox Game Bar.</li><li><strong>45 ajustes de Windows en 6 perfiles:</strong> comenzando por el perfil <strong>Recomendado</strong> de riesgo bajo, con nivel de riesgo y requisitos de reinicio o cierre de sesión visibles por ajuste.</li><li><strong>55 entradas en el catálogo de WinGet, inicio y mantenimiento:</strong> mantiene la gestión de paquetes, la limpieza de temporales y las reparaciones con SFC/DISM o red separadas de los ajustes del registro.</li><li><strong>Vista previa e historial local:</strong> <code>.\\Gonix.ps1 -DryRun -Profile recomendado</code> simula cambios sin elevar permisos, y los ajustes compatibles aplicados se guardan en <code>%ProgramData%\\Gonix</code>, con opción previa de crear un punto de restauración.</li></ul>'],
      ['risks-and-limits', 'Riesgos, límites y expectativas realistas', '<p>Quitar apps o aplicar ajustes no multiplica los FPS por arte de magia. Cualquier mejora real depende del hardware, la temperatura y los procesos que tenías activos; para comprobarlo hay que medir la misma carga antes y después.</p><ul><li><strong>Dependencias entre funciones:</strong> quitar paquetes de Xbox o Store puede afectar el inicio de sesión de Game Pass o la grabación de Game Bar.</li><li><strong>Actualizaciones y políticas de organización:</strong> una actualización de Windows puede restablecer valores, y las políticas de trabajo o estudio prevalecen sobre los cambios locales.</li><li><strong>Rutas distintas para deshacer:</strong> los ajustes compatibles registrados en el historial de Gonix se pueden revertir desde el programa, mientras que las apps eliminadas, los archivos borrados y las reparaciones dependen de Microsoft Store, WinGet o las herramientas de recuperación de Windows.</li></ul>'],
      ['next-steps', 'Empezá por verificar antes de aplicar cambios', '<p>Antes de ejecutar cualquier debloater como administrador, comprobá los archivos que descargaste y revisá qué modifica la herramienta. Seguí con <a href="../verificar-descarga-sha256/" data-track-doc>cómo verificar las descargas de Gonix con SHA-256</a>, <a href="../como-eliminar-bloatware-windows-11-seguridad/" data-track-doc>cómo eliminar bloatware de Windows 11 de forma segura</a> y la <a href="../../guia/" data-track-doc>guía de uso de Gonix</a>.</p>']
    ]
  }
},
{
  reviewed: '2026-12-12',
  references: {
    en: [
      [docs.removeAppx, 'Microsoft Learn · Remove-AppxPackage (Appx module)'],
      [docs.removeProvisioned, 'Microsoft Learn · Remove-AppxProvisionedPackage (DISM module)'],
      [docs.checkpoint, 'Microsoft Learn · Checkpoint-Computer (System Restore point)'],
      [docs.storeFix, 'Microsoft Support · Fix problems with apps from Microsoft Store'],
      [v110Tree, 'GitHub · Gonix v1.1.0 source and preinstalled apps list']
    ],
    es: [
      [docs.removeAppx, 'Microsoft Learn · Remove-AppxPackage (módulo Appx)'],
      [docs.removeProvisioned, 'Microsoft Learn · Remove-AppxProvisionedPackage (módulo DISM)'],
      [docs.checkpoint, 'Microsoft Learn · Checkpoint-Computer (punto de restauración)'],
      [docs.storeFix, 'Soporte técnico de Microsoft · Solucionar problemas con apps de Microsoft Store'],
      [v110Tree, 'GitHub · Código fuente y lista de apps preinstaladas de Gonix v1.1.0']
    ]
  },
  en: {
    slug: 'how-to-safely-debloat-windows-11',
    title: 'How to safely debloat Windows 11',
    description: 'Remove preinstalled Windows 11 apps safely using native Settings first, restore points, read-only Dry Run previews, and curated confirmation in Gonix v1.1.0.',
    intro: 'Removing preinstalled Windows 11 apps safely means starting with native uninstalls, creating a restore point, and confirming only the packages you actually want gone.',
    sections: [
      ['before-you-start', 'Prepare before removing anything', '<p>Before changing Windows settings or removing built-in apps as administrator, verify your downloaded files with <a href="../verify-download-sha256/" data-track-doc>SHA-256 verification</a> and back up important personal data.</p><ul><li><strong>Create a Windows restore point:</strong> Gonix offers to create a restore point before large profile changes and includes a dedicated menu option (<code>Checkpoint-Computer</code> with <code>MODIFY_SETTINGS</code>). Windows enforces a default limit of one restore point every 24 hours.</li><li><strong>Check account scope:</strong> user-level tweaks apply to the account running Gonix, whereas removing AppX packages for all users and deprovisioning affects every account on the PC. Work or school policies can override local settings.</li></ul>'],
      ['native-uninstall-first', 'Start with Windows 11 built-in controls', '<p>For ordinary third-party promotions or apps you rarely open, check <strong>Settings → Apps → Installed apps</strong> first. Many preinstalled apps uninstall cleanly from there without elevated scripts. You can also turn off unwanted startup entries under <strong>Settings → Apps → Startup</strong> before touching registry settings.</p>'],
      ['how-gonix-removes-apps', 'How Gonix v1.1.0 removes preinstalled apps', '<p>Gonix v1.1.0 does not strip arbitrary system components. It inspects a curated list of <strong>17 preinstalled packages</strong>—including Bing News, Bing Weather, Clipchamp, Feedback Hub, Get Help, Maps, Microsoft 365 (Office Hub), Microsoft Teams (personal), Mixed Reality Portal, Movies &amp; TV, People, Skype, Solitaire, Tips, Groove Music / Media Player, Xbox (classic app), and Xbox Game Bar—and asks you to choose which installed entries to remove.</p><ul><li><strong>Explicit package warnings:</strong> Gonix warns that removing the classic <strong>Xbox</strong> app can affect Game Pass or Microsoft Store games requiring Xbox sign-in, and removing <strong>Xbox Game Bar</strong> removes Game Bar recording and shortcuts.</li><li><strong>Two-step removal:</strong> for confirmed apps, Gonix runs <code>Remove-AppxPackage -AllUsers</code> to uninstall the package for existing accounts and <code>Remove-AppxProvisionedPackage -Online</code> so Windows does not automatically reinstall it for future user accounts.</li></ul>'],
      ['pair-with-low-risk-tweaks', 'Preview low-risk settings separately from apps', '<p>Keep app removal separate from broader registry or power changes so you always know what caused a side effect. Before applying any profile in Gonix v1.1.0, run a read-only preview from the extracted folder without administrator rights:</p>' + code('.\\Gonix.ps1 -DryRun -Profile recomendado') + '<p>Inspect each tweak’s risk label and whether it requires signing out or restarting Windows. Leave high-risk <strong>Danger Zone</strong> options untouched unless you understand their thermal, power, or compatibility trade-offs.</p>'],
      ['what-not-to-remove', 'What to avoid removing or disabling', '<p>Avoid broad scripts that forcibly delete Microsoft Store, App Installer (<code>winget</code>), Defender protections, or core Windows frameworks. Removing foundational packages can block future updates or prevent Store apps from installing or signing in.</p>'],
      ['recovering-removed-apps', 'How to reinstall an app you removed', '<p>In Gonix v1.1.0, app removals are written to the operation log under <code>%ProgramData%\\Gonix</code>, <strong>not</strong> to Gonix’s tweak undo history. Gonix does not reinstall removed apps itself.</p><p>If you later need an app back, install it again from <strong>Microsoft Store</strong>, or follow Microsoft’s Store troubleshooting steps (including <strong>Repair</strong> or <strong>Reset</strong> under Installed apps). To learn how to undo registry, service, or profile changes recorded by Gonix, continue to <a href="../how-to-reverse-gonix-settings/" data-track-doc>how to reverse Gonix settings</a>, <a href="../what-is-a-windows-debloater/" data-track-doc>what a Windows debloater does</a>, and the <a href="../../guide/" data-track-doc>Gonix user guide</a>.</p>']
    ]
  },
  es: {
    slug: 'como-eliminar-bloatware-windows-11-seguridad',
    title: 'Cómo eliminar bloatware de Windows 11 de forma segura',
    description: 'Aprendé a quitar apps preinstaladas de Windows 11 con cautela usando primero Configuración, puntos de restauración, vista previa Dry Run y confirmación selectiva en Gonix v1.1.0.',
    intro: 'Quitar aplicaciones preinstaladas de Windows 11 sin sobresaltos implica empezar por las opciones nativas, crear un punto de restauración y confirmar solo los paquetes que realmente querés desinstalar.',
    sections: [
      ['before-you-start', 'Preparate antes de quitar nada', '<p>Antes de modificar ajustes de Windows o desinstalar aplicaciones integradas como administrador, comprobá tu descarga con la <a href="../verificar-descarga-sha256/" data-track-doc>verificación SHA-256</a> y respaldá tus archivos personales importantes.</p><ul><li><strong>Creá un punto de restauración de Windows:</strong> Gonix ofrece crear un punto de restauración antes de aplicar cambios grandes y tiene una opción dedicada en el menú (usa <code>Checkpoint-Computer</code> con <code>MODIFY_SETTINGS</code>). De forma predeterminada, Windows permite un punto cada 24 horas.</li><li><strong>Revisá el alcance por cuenta:</strong> los ajustes por usuario afectan a la cuenta que ejecuta Gonix, mientras que quitar paquetes AppX para todos los usuarios y desaprovisionarlos impacta en todas las cuentas y cuentas futuras. Las políticas de trabajo o estudio pueden prevalecer sobre los ajustes locales.</li></ul>'],
      ['native-uninstall-first', 'Empezá por las opciones integradas de Windows 11', '<p>Para aplicaciones promocionales o programas comunes que no usás, revisá primero <strong>Configuración → Aplicaciones → Aplicaciones instaladas</strong>. Muchas aplicaciones preinstaladas se desinstalan limpiamente desde ahí sin ejecutar scripts con privilegios elevados. También podés desactivar programas al iniciar desde <strong>Configuración → Aplicaciones → Inicio</strong> antes de tocar el registro.</p>'],
      ['how-gonix-removes-apps', 'Cómo quita apps preinstaladas Gonix v1.1.0', '<p>Gonix v1.1.0 no borra componentes arbitrarios del sistema. Consulta una lista acotada de <strong>17 aplicaciones preinstaladas</strong>—entre ellas Noticias (Bing News), El Tiempo (Bing Weather), Clipchamp, Centro de opiniones, Obtener ayuda, Mapas, Microsoft 365 (Office Hub), Microsoft Teams (personal), Portal de realidad mixta, Películas y TV, Contactos (People), Skype, Solitario, Consejos (Tips), Groove Música / Reproductor, Xbox (app clásica) y Xbox Game Bar—y te pide elegir cuáles de las instaladas querés quitar.</p><ul><li><strong>Avisos explícitos:</strong> Gonix advierte que quitar la app clásica de <strong>Xbox</strong> puede impedir iniciar sesión en juegos de Game Pass o Microsoft Store, y que quitar <strong>Xbox Game Bar</strong> elimina la grabación y sus atajos.</li><li><strong>Eliminación en dos pasos:</strong> para las apps confirmadas, Gonix ejecuta <code>Remove-AppxPackage -AllUsers</code> para desinstalarla en los usuarios existentes y <code>Remove-AppxProvisionedPackage -Online</code> para que Windows no vuelva a aprovisionarla en cuentas nuevas.</li></ul>'],
      ['pair-with-low-risk-tweaks', 'Revisá los ajustes de riesgo bajo por separado', '<p>Separá la desinstalación de aplicaciones de los cambios de registro o energía para identificar rápido el origen de cualquier inconveniente. Antes de aplicar un perfil en Gonix v1.1.0, ejecutá una vista previa de solo lectura desde la carpeta extraída sin permisos de administrador:</p>' + code('.\\Gonix.ps1 -DryRun -Profile recomendado') + '<p>Revisá el nivel de riesgo de cada ajuste y si exige reiniciar o cerrar sesión. Evitá los ajustes de riesgo alto en la <strong>ZONA DE PELIGRO</strong> salvo que conozcas sus implicancias térmicas, de consumo o compatibilidad.</p>'],
      ['what-not-to-remove', 'Qué conviene evitar quitar o desactivar', '<p>Evitá scripts agresivos que eliminen a la fuerza Microsoft Store, App Installer (<code>winget</code>), protecciones de seguridad o bibliotecas base de Windows. Quitar componentes centrales puede trabar actualizaciones futuras o impedir instalar y autenticar aplicaciones de la Tienda.</p>'],
      ['recovering-removed-apps', 'Cómo reinstalar una app quitada', '<p>En Gonix v1.1.0, la eliminación de aplicaciones queda registrada en el log de operaciones dentro de <code>%ProgramData%\\Gonix</code>, pero <strong>no</strong> forma parte del historial de reversión de ajustes. Gonix no reinstala aplicaciones eliminadas.</p><p>Si más adelante necesitás recuperar una app, podés reinstalarla desde <strong>Microsoft Store</strong> o usar las opciones de <strong>Reparar</strong> y <strong>Restablecer</strong> en Aplicaciones instaladas según la guía oficial de Microsoft. Para deshacer ajustes del registro, servicios o perfiles guardados por Gonix, seguí con <a href="../como-revertir-ajustes-de-gonix/" data-track-doc>cómo revertir ajustes de Gonix</a>, <a href="../que-es-un-windows-debloater/" data-track-doc>qué es un Windows debloater</a> y la <a href="../../guia/" data-track-doc>guía de uso de Gonix</a>.</p>']
    ]
  }
},
{
  reviewed: '2026-12-12',
  references: {
    en: [
      [docs.systemRestore, 'Microsoft Support · System Restore in Windows'],
      [docs.recoveryOptions, 'Microsoft Support · Recovery options in Windows'],
      [docs.checkpoint, 'Microsoft Learn · Checkpoint-Computer (System Restore point)'],
      [docs.winget, 'Microsoft Learn · Windows Package Manager (WinGet)'],
      [v110Tree, 'GitHub · Gonix v1.1.0 source, history, and -RestoreAll']
    ],
    es: [
      [docs.systemRestore, 'Soporte técnico de Microsoft · Restaurar sistema en Windows'],
      [docs.recoveryOptions, 'Soporte técnico de Microsoft · Opciones de recuperación en Windows'],
      [docs.checkpoint, 'Microsoft Learn · Checkpoint-Computer (punto de restauración)'],
      [docs.winget, 'Microsoft Learn · Administrador de paquetes de Windows (WinGet)'],
      [v110Tree, 'GitHub · Código fuente, historial y -RestoreAll de Gonix v1.1.0']
    ]
  },
  en: {
    slug: 'how-to-reverse-gonix-settings',
    title: 'How to reverse Gonix settings',
    description: 'Undo recorded batches or individual tweaks in Gonix v1.1.0, run -RestoreAll, use Windows System Restore, and know what sits outside the undo history.',
    intro: 'Gonix v1.1.0 records supported setting changes locally so you can undo an entire batch, revert a single tweak, or run -RestoreAll before falling back to a Windows restore point.',
    sections: [
      ['how-undo-history-works', 'How Gonix v1.1.0 records changes', '<p>Before applying supported settings—such as registry tweaks, manual service changes, optional features, power plans, Core Parking, or DNS settings—Gonix saves prior values locally in <code>%ProgramData%\\Gonix\\historial.json</code>, grouped by batch.</p><p>If a previous session was interrupted mid-change, Gonix checks pending recovery records on startup and writes the recovered state into history before continuing.</p>'],
      ['undo-a-batch', 'Undo a recorded batch from the menu', '<p>Run Gonix as administrator and open option <strong>5 · View history and undo changes</strong> from the main menu.</p><ul><li>Press <strong>F</strong> to filter batches by date or setting name.</li><li>Enter a batch number and confirm to revert every change in that batch in reverse order.</li><li>Press <strong>R</strong> to restore all recorded changes across every batch.</li></ul><p>If any item fails to revert, Gonix keeps the remaining entry in history so it is not lost. Some changes require signing out or restarting Windows to take effect.</p>'],
      ['undo-one-setting', 'Revert or reset an individual setting', '<p>In the individual settings menu, selecting a setting that is already applied attempts to restore the previous value stored in Gonix’s history.</p><p>If no prior value exists in history, Gonix can offer a documented Windows default instead. Keep in mind that resetting to the Windows default can overwrite a custom value you already had before using Gonix.</p>'],
      ['restore-all-cli', 'Revert all recorded changes with -RestoreAll', '<p>To undo every batch recorded by Gonix from an elevated Windows PowerShell 5.1 window inside the extracted Gonix folder, run:</p>' + code('.\\Gonix.ps1 -RestoreAll') + '<p>Gonix asks for confirmation before running, reverts changes in reverse order, and prints how many recorded items succeeded out of the total.</p>'],
      ['windows-restore-point', 'When to use a Windows restore point', '<p>Windows restore points (created via option <strong>8</strong> or when prompted before large profile changes) use Windows System Protection and are separate from <code>%ProgramData%\\Gonix\\historial.json</code>.</p><p>If you want to roll back system files, drivers, and registry state together, open <strong>System Restore</strong> by pressing <code>Win + R</code>, running <code>rstrui.exe</code>, or opening <strong>Control Panel → Recovery → Open System Restore</strong> (or via WinRE if Windows will not start normally). System Restore does not delete personal documents.</p>'],
      ['not-covered-by-undo', 'What Gonix’s undo history does not cover', '<p>Several actions use separate recovery paths outside Gonix’s tweak history:</p><ul><li><strong>Removed preinstalled apps:</strong> reinstall them from Microsoft Store as explained in <a href="../how-to-safely-debloat-windows-11/" data-track-doc>how to safely debloat Windows 11</a>.</li><li><strong>Packages installed via WinGet:</strong> remove them with <code>winget uninstall --id &lt;ID&gt; --exact</code>.</li><li><strong>Temporary file and Recycle Bin cleanup:</strong> deletion cannot be undone from history (files in use are skipped).</li><li><strong>Windows repairs:</strong> SFC, DISM, network resets, and Windows Update resets modify Windows state directly rather than creating a rollback batch.</li><li><strong>Changes reverted by Windows or policies:</strong> option <strong>9 · Detect reverted settings</strong> inspects only applied tweaks saved in history and does not reapply anything without your confirmation.</li></ul>'],
      ['before-uninstalling', 'Before uninstalling Gonix', '<p>Undo any tweaks you want restored <strong>before</strong> removing the program. Then delete the extracted ZIP folder, or run <code>winget uninstall --id Gonix.Gonix --exact</code> if you installed Gonix through WinGet. History and logs stay in <code>%ProgramData%\\Gonix</code>, and language settings stay in <code>%APPDATA%\\Gonix\\settings.json</code>. See the <a href="../../guide/" data-track-doc>Gonix user guide</a> for installation and troubleshooting details.</p>']
    ]
  },
  es: {
    slug: 'como-revertir-ajustes-de-gonix',
    title: 'Cómo revertir ajustes de Gonix',
    description: 'Deshacé lotes registrados o ajustes individuales en Gonix v1.1.0, usá -RestoreAll, recurrí a Restaurar sistema en Windows y conocé qué queda fuera del historial.',
    intro: 'Gonix v1.1.0 guarda de forma local los cambios compatibles para que puedas deshacer un lote completo, revertir un ajuste puntual o ejecutar -RestoreAll antes de acudir a un punto de restauración.',
    sections: [
      ['how-undo-history-works', 'Cómo registra los cambios Gonix v1.1.0', '<p>Antes de aplicar ajustes compatibles—como claves del registro, cambios manuales de servicios, funciones opcionales, planes de energía, Core Parking o DNS—Gonix guarda los valores previos en <code>%ProgramData%\\Gonix\\historial.json</code>, agrupados por lote.</p><p>Si una sesión previa se interrumpió a mitad de un cambio, Gonix revisa al iniciar los archivos pendientes de recuperación y registra el estado recuperado en el historial antes de continuar.</p>'],
      ['undo-a-batch', 'Deshacer un lote registrado desde el menú', '<p>Abrí Gonix como administrador y entrá en la opción <strong>5 · Ver historial y deshacer cambios</strong> del menú principal.</p><ul><li>Presioná <strong>F</strong> para filtrar los lotes por fecha o nombre del ajuste.</li><li>Elegí el número de lote y confirmá para revertir todos sus cambios en orden inverso.</li><li>Usá <strong>R</strong> para restaurar todos los cambios registrados de todos los lotes.</li></ul><p>Si algún cambio falla al revertirse, Gonix lo conserva en el historial para no perderlo. Algunos ajustes requieren cerrar sesión o reiniciar Windows para verse reflejados.</p>'],
      ['undo-one-setting', 'Revertir o restablecer un ajuste individual', '<p>Dentro del menú de ajustes individuales, volver a seleccionar un ajuste ya aplicado intenta restaurar el valor previo guardado en el historial de Gonix.</p><p>Si el historial no tiene un valor previo, Gonix puede ofrecer el valor predeterminado documentado de Windows. Tené en cuenta que restablecer al valor predeterminado puede reemplazar una personalización anterior que ya tuvieras antes de usar Gonix.</p>'],
      ['restore-all-cli', 'Revertir todos los cambios con -RestoreAll', '<p>Para deshacer todos los lotes registrados por Gonix desde Windows PowerShell 5.1 como administrador, dentro de la carpeta extraída de Gonix, ejecutá:</p>' + code('.\\Gonix.ps1 -RestoreAll') + '<p>Gonix pide confirmación antes de iniciar, intenta revertir las entradas en orden inverso e informa cuántos cambios se restauraron sobre el total.</p>'],
      ['windows-restore-point', 'Cuándo usar un punto de restauración de Windows', '<p>Los puntos de restauración de Windows (creados con la opción <strong>8</strong> o desde el aviso previo a perfiles grandes) usan Protección del sistema de Windows y son independientes de <code>%ProgramData%\\Gonix\\historial.json</code>.</p><p>Si necesitás volver atrás archivos del sistema, controladores y el registro en conjunto, abrí <strong>Restaurar sistema</strong> con <code>Win + R</code> ejecutando <code>rstrui.exe</code>, desde <strong>Panel de control → Recuperación → Abrir Restaurar sistema</strong>, o desde WinRE si Windows no inicia con normalidad. Restaurar sistema no borra documentos personales.</p>'],
      ['not-covered-by-undo', 'Qué queda fuera del historial de reversión', '<p>Otras acciones tienen vías de recuperación separadas fuera del historial de ajustes:</p><ul><li><strong>Apps preinstaladas eliminadas:</strong> se reinstalan desde Microsoft Store como se explica en <a href="../como-eliminar-bloatware-windows-11-seguridad/" data-track-doc>cómo eliminar bloatware de Windows 11 de forma segura</a>.</li><li><strong>Paquetes instalados con WinGet:</strong> se desinstalan con <code>winget uninstall --id &lt;ID&gt; --exact</code>.</li><li><strong>Limpieza de temporales y papelera:</strong> la eliminación no se deshace desde el historial (los archivos en uso se omiten).</li><li><strong>Reparaciones de Windows:</strong> SFC, DISM y los restablecimientos de red o Windows Update actúan directo sobre el sistema y no generan un lote reversible.</li><li><strong>Cambios revertidos por Windows o políticas:</strong> la opción <strong>9 · Detectar ajustes revertidos</strong> compara solo ajustes aplicados guardados en el historial y no reaplica nada sin tu confirmación.</li></ul>'],
      ['before-uninstalling', 'Antes de desinstalar Gonix', '<p>Revisá y deshacé los ajustes que quieras restaurar <strong>antes</strong> de quitar el programa. Luego eliminá la carpeta extraída del ZIP o ejecutá <code>winget uninstall --id Gonix.Gonix --exact</code> si lo instalaste por WinGet. El historial y los registros se conservan por separado en <code>%ProgramData%\\Gonix</code>, y el idioma elegido en <code>%APPDATA%\\Gonix\\settings.json</code>. Consultá la <a href="../../guia/" data-track-doc>guía de uso de Gonix</a> para instalación y solución de problemas.</p>']
    ]
  }
},
{
  reviewed: '2026-12-12',
  references: {
    en: [
      [docs.gamingPerf, 'Microsoft Support · Device Security in the Windows Security app'],
      [docs.coreParking, 'Microsoft Learn · Options for Core Parking (CPMinCores)'],
      [docs.tcpOptions, 'Microsoft Learn · IPPROTO_TCP socket options (TCP_NODELAY)'],
      [docs.scheduling, 'Microsoft Learn · Thread scheduling priorities'],
      [v110Tree, 'GitHub · Gonix v1.1.0 profiles, tweaks, and BENCHMARKS.md']
    ],
    es: [
      [docs.gamingPerf, 'Soporte técnico de Microsoft · Seguridad del dispositivo en Seguridad de Windows'],
      [docs.coreParking, 'Microsoft Learn · Opciones de Core Parking (CPMinCores)'],
      [docs.tcpOptions, 'Microsoft Learn · Opciones de socket IPPROTO_TCP (TCP_NODELAY)'],
      [docs.scheduling, 'Microsoft Learn · Prioridades de planificación de hilos'],
      [v110Tree, 'GitHub · Perfiles, ajustes y BENCHMARKS.md de Gonix v1.1.0']
    ]
  },
  en: {
    slug: 'windows-11-optimization-guide',
    title: 'Windows 11 optimization guide',
    description: 'Optimize Windows 11 safely by separating measurable changes from unverified FPS myths, comparing Gonix v1.1.0 profiles, and keeping changes reversible.',
    intro: 'A useful Windows 11 optimization workflow starts with a baseline, distinguishes documented system behavior from unverified claims, and avoids high-risk trade-offs unless you measure a real benefit.',
    sections: [
      ['start-with-baseline', 'Measure a baseline before changing anything', '<p>No tweak or profile guarantees higher FPS, faster boot times, or longer battery life on every PC. Hardware limits, thermal throttling, drivers, and background apps matter more than registry switches.</p><p>In Gonix v1.1.0, save a local snapshot before editing settings, then compare after restarting if a tweak requires it:</p>' + code('.\\Gonix.ps1 -Diagnostics > before.json\n.\\Gonix.ps1 -Diagnostics -Baseline .\\before.json') + '<p>Because <code>-Diagnostics</code> only samples CPU and memory, measure boot times or game frame times (average FPS and 1% lows) separately with the same scene, resolution, and cap, as described in <a href="' + repo + '/blob/v1.1.0/BENCHMARKS.md">BENCHMARKS.md</a>.</p>'],
      ['low-risk-profiles', 'Compare Gonix v1.1.0 profiles by scope', '<p>Gonix v1.1.0 organizes its <strong>45 settings</strong> into six profiles so you do not have to apply power or high-risk tweaks just to reduce desktop noise:</p><ul><li><strong>Recommended (10 low-risk tweaks):</strong> lowers telemetry, hides Start suggestions and widgets, removes Bing search suggestions, disables advertising ID and feedback prompts, and enables file extensions and taskbar End Task without touching power or CPU scheduling.</li><li><strong>Office (13 tweaks):</strong> builds on Recommended by disabling activity history, startup delay, and Edge background mode.</li><li><strong>Laptop (12 tweaks):</strong> builds on Recommended by limiting background apps and Edge background processes while keeping hibernation intact and avoiding forced high-power plans.</li><li><strong>Gaming (19 tweaks) and Advanced gaming (23 tweaks):</strong> add Game Mode, GameDVR off, mouse acceleration off, Hardware-accelerated GPU scheduling (HAGS), USB selective suspend off on powered ports, network throttling and experimental Nagle settings—plus high-risk power, Core Parking, priority, and fullscreen options only in Advanced gaming.</li></ul>'],
      ['verified-vs-unverified', 'Documented behavior vs. unverified claims', '<p>Treat verifiable behavior separately from claims that lack reproducible evidence on current Windows 11 builds:</p><ul><li><strong>Directly verifiable:</strong> disabling startup apps, Edge <code>StartupBoostEnabled</code>, or hibernation frees measurable startup slots or disk space; disabling GameDVR or background apps changes documented Windows behaviors.</li><li><strong>Documented APIs with workload-dependent impact:</strong> Windows documents Game Mode, HAGS (<code>HwSchMode</code>), Core Parking minimum unparked percentage (<code>CPMinCores</code>), <code>Win32PrioritySeparation</code>, and Winsock <code>TCP_NODELAY</code>. Whether any of them helps or hurts latency, frame-time stability, or throughput depends on your exact workload and drivers.</li><li><strong>Unverified on current builds:</strong> settings such as <code>NetworkThrottlingIndex</code> or setting <code>SysMain</code> to Manual on an SSD have pending measurement under Gonix’s benchmark protocol and should not be treated as guaranteed speedups.</li></ul>'],
      ['high-risk-tradeoffs', 'High-risk settings, hardware restrictions, and security limits', '<p>High-risk tweaks in Gonix v1.1.0’s <strong>Danger Zone</strong> carry real downsides: the <strong>Ultimate Performance</strong> power plan raises power draw and heat and is unavailable on Modern Standby laptops; disabling <strong>Core Parking</strong> is restricted on laptops and certain Ryzen X3D systems; and changing fullscreen optimizations can behave differently per game.</p><p>Microsoft also notes that disabling security features such as Memory Integrity to chase minor frame-rate changes lowers protection against malicious code injection. Keep Windows security features active unless you are evaluating an isolated test setup.</p>'],
      ['preview-and-undo', 'Preview first, apply in small steps, and keep undo ready', '<p>Preview any profile without administrator rights using <code>.\\Gonix.ps1 -DryRun -Profile recomendado</code>, create a Windows restore point beforehand, and restart when required (such as for HAGS, Nagle, network throttling, or <code>Win32PrioritySeparation</code>). If an adjustment causes issues, see <a href="../how-to-reverse-gonix-settings/" data-track-doc>how to reverse Gonix settings</a>, <a href="../how-to-safely-debloat-windows-11/" data-track-doc>how to safely debloat Windows 11</a>, and the <a href="../../guide/" data-track-doc>Gonix user guide</a>.</p>']
    ]
  },
  es: {
    slug: 'guia-de-optimizacion-windows-11',
    title: 'Guía de optimización de Windows 11',
    description: 'Optimizá Windows 11 con criterio separando comportamiento comprobable de mitos de FPS, comparando los perfiles de Gonix v1.1.0 y manteniendo la reversión lista.',
    intro: 'Optimizar Windows 11 con prudencia empieza por medir una línea base, distinguir lo que está documentado de las promesas sin evidencia y evitar cambios de alto riesgo si no aportan una mejora medible.',
    sections: [
      ['start-with-baseline', 'Medí una línea base antes de cambiar nada', '<p>Ningún ajuste ni perfil garantiza más FPS, arranques más rápidos ni mayor batería en todas las PC. Los límites del hardware, la temperatura, los controladores y las apps abiertas pesan más que un cambio en el registro.</p><p>En Gonix v1.1.0 podés guardar un diagnóstico local antes de aplicar cambios y compararlo luego de reiniciar cuando el ajuste lo exija:</p>' + code('.\\Gonix.ps1 -Diagnostics > before.json\n.\\Gonix.ps1 -Diagnostics -Baseline .\\before.json') + '<p>Como <code>-Diagnostics</code> solo toma muestras de CPU y memoria, medí por separado tiempos de arranque o tiempos por cuadro (FPS promedio y 1% lows) con la misma escena, resolución y límite, siguiendo <a href="' + repo + '/blob/v1.1.0/BENCHMARKS.md">BENCHMARKS.md</a>.</p>'],
      ['low-risk-profiles', 'Compará los perfiles de Gonix v1.1.0 según el objetivo', '<p>Gonix v1.1.0 agrupa sus <strong>45 ajustes</strong> en seis perfiles para no mezclar mejoras cotidianas con cambios agresivos de energía:</p><ul><li><strong>Recomendado (10 ajustes de riesgo bajo):</strong> reduce telemetría, quita sugerencias del Inicio, widgets y Bing en la búsqueda, desactiva ID de publicidad y solicitudes de comentarios, y activa extensiones de archivo y Finalizar tarea sin tocar energía ni CPU.</li><li><strong>Oficina (13 ajustes):</strong> suma desactivar historial de actividad, retraso de arranque y ejecución en segundo plano de Edge.</li><li><strong>Notebook (12 ajustes):</strong> parte de Recomendado y limita apps y procesos de Edge en segundo plano, conservando la hibernación y evitando forzar planes de alto consumo.</li><li><strong>Gaming (19 ajustes) y Gaming avanzado (23 ajustes):</strong> suman Modo Juego, GameDVR desactivado, aceleración del mouse desactivada, programación de GPU acelerada por hardware (HAGS), suspensión selectiva USB en puertos con corriente, límite de red y Nagle experimental; solo Gaming avanzado agrega energía de alto riesgo, Core Parking, prioridad de procesador y pantalla completa.</li></ul>'],
      ['verified-vs-unverified', 'Comportamiento documentado frente a afirmaciones sin evidencia', '<p>Conviene separar lo comprobable de los efectos que requieren medición en tu compilación actual de Windows 11:</p><ul><li><strong>Verificable directamente:</strong> quitar apps del inicio, desactivar <code>StartupBoostEnabled</code> en Edge o desactivar la hibernación libera entradas de arranque o espacio en disco medibles; desactivar GameDVR o apps en segundo plano modifica conductas documentadas.</li><li><strong>APIs documentadas con efecto según la carga:</strong> Windows documenta Modo Juego, HAGS (<code>HwSchMode</code>), el porcentaje mínimo de núcleos sin estacionar en Core Parking (<code>CPMinCores</code>), <code>Win32PrioritySeparation</code> y <code>TCP_NODELAY</code> en Winsock. Que mejoren o empeoren la latencia, la estabilidad de cuadros o el caudal depende de cada juego y controlador.</li><li><strong>Sin evidencia generalizable en compilaciones actuales:</strong> ajustes como <code>NetworkThrottlingIndex</code> o pasar <code>SysMain</code> a Manual en SSD figuran pendientes de medición en el protocolo de Gonix y no deben darse por mejoras garantizadas.</li></ul>'],
      ['high-risk-tradeoffs', 'Ajustes de riesgo alto, límites de hardware y seguridad', '<p>Los ajustes de riesgo alto en la <strong>ZONA DE PELIGRO</strong> de Gonix v1.1.0 tienen contrapartidas reales: el plan <strong>Máximo rendimiento</strong> aumenta consumo y temperatura y no está disponible en equipos con Modern Standby; desactivar <strong>Core Parking</strong> está restringido en notebooks y ciertos Ryzen X3D; y modificar optimizaciones de pantalla completa varía según el juego.</p><p>Microsoft también advierte que desactivar protecciones como Integridad de memoria para buscar pequeños cambios en FPS reduce la defensa frente a inyección de código. Mantené activas las protecciones de Windows salvo pruebas aisladas.</p>'],
      ['preview-and-undo', 'Simulá primero, aplicá por etapas y conservá la reversión', '<p>Ejecutá una vista previa sin permisos de administrador con <code>.\\Gonix.ps1 -DryRun -Profile recomendado</code>, creá un punto de restauración previo y reiniciá cuando el ajuste lo requiera (por ejemplo HAGS, Nagle, límite de red o <code>Win32PrioritySeparation</code>). Si algo no aporta mejora o genera fallos, consultá <a href="../como-revertir-ajustes-de-gonix/" data-track-doc>cómo revertir ajustes de Gonix</a>, <a href="../como-eliminar-bloatware-windows-11-seguridad/" data-track-doc>cómo eliminar bloatware de Windows 11 de forma segura</a> y la <a href="../../guia/" data-track-doc>guía de uso de Gonix</a>.</p>']
    ]
  }
},
{
  reviewed: '2026-12-12',
  references: {
    en: [
      [docs.winget, 'Microsoft Learn · Windows Package Manager (WinGet)'],
      [docs.checkpoint, 'Microsoft Learn · Checkpoint-Computer (System Restore point)'],
      [docs.recoveryOptions, 'Microsoft Support · Recovery options in Windows'],
      [v110Tree, 'GitHub · Gonix v1.1.0 source and CLI parameters']
    ],
    es: [
      [docs.winget, 'Microsoft Learn · Administrador de paquetes de Windows (WinGet)'],
      [docs.checkpoint, 'Microsoft Learn · Checkpoint-Computer (punto de restauración)'],
      [docs.recoveryOptions, 'Soporte técnico de Microsoft · Opciones de recuperación en Windows'],
      [v110Tree, 'GitHub · Código fuente y parámetros CLI de Gonix v1.1.0']
    ]
  },
  en: {
    slug: 'how-to-use-gonix',
    title: 'How to use Gonix',
    description: 'Walk through the Gonix v1.1.0 console menus, inspect tweaks with B and d N, export or import JSON configs, and use read-only CLI modes safely.',
    intro: 'This operational walkthrough covers how to use Gonix v1.1.0’s console menus, inspection shortcuts, and config files once you have installed and verified the package.',
    sections: [
      ['start-safely', 'Check modes and account scope before launching', '<p>For installation commands and download checks, follow the <a href="../../guide/" data-track-doc>Gonix user guide</a> and <a href="../verify-download-sha256/" data-track-doc>SHA-256 verification guide</a>. Inside Gonix v1.1.0, Windows PowerShell 5.1 is required and permissions depend on the task:</p><ul><li><strong>Read-only modes (no admin needed):</strong> <code>-DryRun</code> (for a profile or config import) and <code>-Diagnostics</code> (with optional <code>-Baseline</code>).</li><li><strong>Elevated modes (administrator required):</strong> applying profiles or tweaks, importing a configuration, uninstalling apps, running maintenance, and restoring history. Per-user settings apply to the account running Gonix, even when elevating with another account.</li></ul>'],
      ['navigate-main-menu', 'Navigate the Gonix v1.1.0 main menu', '<p>Launching <code>Gonix.bat</code> opens the console menu grouped around clear boundaries:</p><ul><li><strong>1 · Apply a profile:</strong> choose among the six profiles or press <strong>I</strong> to import a saved config file.</li><li><strong>2 · Choose tweaks manually:</strong> browse Privacy, System, Performance &amp; network, preinstalled app removal (<strong>4</strong>), or Danger Zone (<strong>5</strong>).</li><li><strong>3 · Gaming recommendations:</strong> read-only hardware and driver-date check reported by Windows, plus per-game GPU preference where supported.</li><li><strong>4 · Manage applications:</strong> inspect the 55-entry WinGet catalog (verify IDs with <code>winget show --id &lt;ID&gt; --exact --source winget</code> first) and startup entries across Registry <code>Run</code>, your Startup folder, and eligible scheduled tasks.</li><li><strong>5–9 &amp; L:</strong> open <strong>5</strong> History &amp; undo, <strong>6</strong> Windows Update options, <strong>7</strong> Clean &amp; repair Windows, <strong>8</strong> Create restore point, <strong>9</strong> Detect reverted settings, or press <strong>L</strong> to switch between English and Latin American Spanish (saved in <code>%APPDATA%\\Gonix\\settings.json</code>).</li></ul>'],
      ['inspect-before-applying', 'Inspect tweaks, risk levels, and [??] states', '<p>Inside the individual settings menu, press <strong>B</strong> to search by name, description, or ID, and enter <code>d N</code> (for example <code>d 3</code>) to inspect setting <code>N</code> before toggling it.</p><ul><li><strong>Risk and restart labels:</strong> check whether a tweak is low, medium, or high risk and whether it requires signing out or restarting Windows.</li><li><strong><code>[??]</code> indicator:</strong> means Gonix could not confirm the current state; inspect its details and history before applying or resetting it.</li><li><strong>Option 9 (Detect reverted settings):</strong> checks only applied tweaks saved in <code>%ProgramData%\\Gonix</code> that Windows or an organization policy changed, and never reapplies anything without confirmation.</li></ul>'],
      ['export-and-import', 'Export, preview, and import a configuration', '<p>To reuse a tested selection across setups, export your current selection and preview any import before applying it:</p>' + code('.\\Gonix.ps1 -ExportConfig .\\gonix-config.json\n.\\Gonix.ps1 -DryRun -ImportConfig .\\gonix-config.json\n.\\Gonix.ps1 -ImportConfig .\\gonix-config.json') + '<p><code>-ExportConfig</code> refuses to overwrite an existing file, and <code>-ImportConfig</code> asks for confirmation and adds the listed tweaks without disabling other tweaks already active on the PC. Adding <code>-NonInteractive</code> requires administrator rights and admits low- and medium-risk tweaks only.</p>'],
      ['cross-guides', 'Continue by topic', '<p>Pair this workflow with <a href="../windows-11-optimization-guide/" data-track-doc>the Windows 11 optimization guide</a>, <a href="../windows-privacy-and-telemetry/" data-track-doc>Windows privacy and telemetry</a>, <a href="../how-to-safely-debloat-windows-11/" data-track-doc>safe Windows 11 debloating</a>, and <a href="../how-to-reverse-gonix-settings/" data-track-doc>how to reverse Gonix settings</a>.</p>']
    ]
  },
  es: {
    slug: 'como-usar-gonix',
    title: 'Cómo usar Gonix',
    description: 'Recorré los menús de consola de Gonix v1.1.0, inspeccioná ajustes con B y d N, exportá o importá archivos JSON y usá los modos de solo lectura sin riesgos.',
    intro: 'Esta guía operativa explica cómo moverte por los menús de consola, los atajos de inspección y las configuraciones JSON de Gonix v1.1.0 una vez que ya instalaste y verificaste el paquete.',
    sections: [
      ['start-safely', 'Revisá los modos y la cuenta antes de abrir el programa', '<p>Para comandos de instalación y verificación inicial, seguí la <a href="../../guia/" data-track-doc>guía general de Gonix</a> y la <a href="../verificar-descarga-sha256/" data-track-doc>guía de verificación SHA-256</a>. En Gonix v1.1.0 necesitás Windows PowerShell 5.1 y los permisos cambian según la tarea:</p><ul><li><strong>Modos de solo lectura (sin administrador):</strong> <code>-DryRun</code> (para un perfil o una importación) y <code>-Diagnostics</code> (con <code>-Baseline</code> opcional).</li><li><strong>Modos con elevación (administrador obligatorio):</strong> aplicar perfiles o ajustes, importar configuraciones, desinstalar apps, ejecutar mantenimiento y restaurar historial. Los ajustes por usuario se aplican a la cuenta que ejecuta Gonix, incluso si elevás con otra cuenta.</li></ul>'],
      ['navigate-main-menu', 'Recorré el menú principal de Gonix v1.1.0', '<p>Al abrir <code>Gonix.bat</code> ves las funciones organizadas por ámbito:</p><ul><li><strong>1 · Aplicar un perfil:</strong> elegí uno de los seis perfiles o presioná <strong>I</strong> para importar un archivo de configuración.</li><li><strong>2 · Elegir ajustes manualmente:</strong> explorá Privacidad, Sistema, Rendimiento y red, desinstalación de apps preinstaladas (<strong>4</strong>) o ZONA DE PELIGRO (<strong>5</strong>).</li><li><strong>3 · Ver recomendaciones para juegos:</strong> lectura del hardware y fechas de controladores informadas por Windows, más preferencia de GPU por juego cuando corresponde.</li><li><strong>4 · Administrar aplicaciones:</strong> catálogo de 55 entradas de WinGet (comprobá el ID antes con <code>winget show --id &lt;ID&gt; --exact --source winget</code>) y programas al iniciar en claves <code>Run</code>, carpeta Inicio y tareas programadas admitidas.</li><li><strong>5–9 y L:</strong> abrí <strong>5</strong> Historial y deshacer, <strong>6</strong> Actualizaciones de Windows, <strong>7</strong> Limpiar y reparar Windows, <strong>8</strong> Crear punto de restauración, <strong>9</strong> Detectar ajustes revertidos o presioná <strong>L</strong> para alternar entre español latinoamericano e inglés (guardado en <code>%APPDATA%\\Gonix\\settings.json</code>).</li></ul>'],
      ['inspect-before-applying', 'Inspeccioná ajustes, riesgo y el estado [??]', '<p>Dentro del menú de ajustes individuales, presioná <strong>B</strong> para buscar por nombre, descripción o ID, y escribí <code>d N</code> (por ejemplo <code>d 3</code>) para leer el detalle del ajuste <code>N</code> antes de cambiarlo.</p><ul><li><strong>Etiquetas de riesgo y reinicio:</strong> verificá si el riesgo es bajo, medio o alto y si exige cerrar sesión o reiniciar Windows.</li><li><strong>Indicador <code>[??]</code>:</strong> señala que Gonix no pudo confirmar el estado actual; revisá su detalle y el historial antes de aplicarlo o restablecerlo.</li><li><strong>Opción 9 (Detectar ajustes revertidos):</strong> compara solo ajustes aplicados guardados en <code>%ProgramData%\\Gonix</code> que Windows o una política cambiaron, sin reaplicar nada sin tu confirmación.</li></ul>'],
      ['export-and-import', 'Exportá, simulá e importá una configuración', '<p>Para repetir una selección ya probada, exportá tu configuración y previsualizá la importación antes de aplicarla:</p>' + code('.\\Gonix.ps1 -ExportConfig .\\gonix-config.json\n.\\Gonix.ps1 -DryRun -ImportConfig .\\gonix-config.json\n.\\Gonix.ps1 -ImportConfig .\\gonix-config.json') + '<p><code>-ExportConfig</code> no sobrescribe un archivo existente, e <code>-ImportConfig</code> pide confirmación y suma los ajustes listados sin desactivar otros ajustes ya activos en el equipo. Si agregás <code>-NonInteractive</code>, exige permisos de administrador y admite únicamente ajustes de riesgo bajo o medio.</p>'],
      ['cross-guides', 'Seguí por tema', '<p>Combiná este flujo con la <a href="../guia-de-optimizacion-windows-11/" data-track-doc>guía de optimización de Windows 11</a>, <a href="../privacidad-y-telemetria-en-windows/" data-track-doc>privacidad y telemetría en Windows</a>, <a href="../como-eliminar-bloatware-windows-11-seguridad/" data-track-doc>cómo eliminar bloatware de forma segura</a> y <a href="../como-revertir-ajustes-de-gonix/" data-track-doc>cómo revertir ajustes de Gonix</a>.</p>']
    ]
  }
},
{
  reviewed: '2026-12-12',
  references: {
    en: [
      [docs.diagPrivacy, 'Microsoft Support · Diagnostics, feedback, and privacy in Windows'],
      [docs.diagDataOrg, 'Microsoft Learn · Configure Windows diagnostic data in your organization'],
      [repo + '/blob/v1.1.0/PRIVACY.md', 'GitHub · Gonix v1.1.0 application and website privacy policy'],
      [v110Tree, 'GitHub · Gonix v1.1.0 privacy tweaks and Full Privacy profile']
    ],
    es: [
      [docs.diagPrivacy, 'Soporte técnico de Microsoft · Diagnósticos, comentarios y privacidad en Windows'],
      [docs.diagDataOrg, 'Microsoft Learn · Configurar datos de diagnóstico de Windows en la organización'],
      [repo + '/blob/v1.1.0/PRIVACY.md#privacidad', 'GitHub · Política de privacidad de la app y del sitio de Gonix v1.1.0'],
      [v110Tree, 'GitHub · Ajustes de privacidad y perfil Privacidad total de Gonix v1.1.0']
    ]
  },
  en: {
    slug: 'windows-privacy-and-telemetry',
    title: 'Windows privacy and telemetry',
    description: 'Understand Windows 11 diagnostic data levels, what Gonix v1.1.0 privacy settings actually change, trade-offs on Home/Pro vs. Enterprise, and how app and website privacy stay separate.',
    intro: 'Adjusting Windows 11 privacy reduces optional diagnostic sharing, suggestions, and background tracking signals, but it does not make Windows completely silent or guarantee absolute privacy.',
    sections: [
      ['windows-telemetry-levels', 'How Windows 11 diagnostic data levels work', '<p>Microsoft splits Windows diagnostic data into clear tiers documented in Windows Settings (<strong>Privacy &amp; security → Diagnostics &amp; feedback</strong>) and Group Policy (<code>AllowTelemetry</code>):</p><ul><li><strong>Required (value <code>1</code>):</strong> sends basic device, capability, and reliability data needed to keep Windows secure and updated.</li><li><strong>Optional (value <code>3</code>):</strong> adds device health, browsing/app activity, and enhanced crash dumps that may include fragments of open files. Turning optional data off does not break normal security updates.</li><li><strong>Diagnostic data off (value <code>0</code>):</strong> supported only on Windows Enterprise, Education, and Server editions; on Windows Home and Pro, Microsoft treats value <code>0</code> as Required (<code>1</code>).</li></ul><p>Even with diagnostic data minimized, Windows Update, Microsoft Store, Defender, and signed-in Microsoft accounts still contact their respective services.</p>'],
      ['gonix-privacy-settings', 'What Gonix v1.1.0 changes (and its real limits)', '<p>Gonix v1.1.0 includes privacy settings you can apply individually or via the <strong>Recommended</strong> (low-risk essentials) and <strong>Full privacy</strong> (15 tweaks) profiles:</p><ul><li><strong>Low-risk settings:</strong> sets <code>AllowTelemetry</code> to <code>1</code> (Required), turns off Start suggestions and silent suggested app installs, hides Widgets and Bing search suggestions, disables Advertising ID, tailored experiences, online speech acceptance, feedback prompts, activity history, and policies for Copilot and Recall where supported.</li><li><strong>Medium-risk settings:</strong> blocks Windows location access (<code>DisableLocation = 1</code>) and disables automatic Windows Defender sample submission (<code>SubmitSamplesConsent = 2</code>) in Full privacy; the System category also offers setting the <code>DiagTrack</code> service separately.</li></ul><p>Work or school management policies override local registry entries, and major Windows updates can reset user preferences.</p>'],
      ['gonix-app-vs-website', 'Gonix application privacy vs. website privacy', '<p>Keep Windows system settings distinct from how Gonix itself handles data:</p><ul><li><strong>Gonix desktop app:</strong> stores operation logs and undo history locally in <code>%ProgramData%\\Gonix</code> and language preference in <code>%APPDATA%\\Gonix\\settings.json</code>. <code>-Diagnostics</code> stays local unless you save and share it—always review reports and configs before sharing.</li><li><strong>Gonix website:</strong> Google Analytics loads only after you explicitly accept analytics in the consent bar, with advertising features turned off. Public repository counts are fetched from GitHub independently of that preference. See the <a href="../../privacy/" data-track-doc>website privacy policy</a>.</li></ul>'],
      ['risks-and-reversibility', 'Trade-offs and how to undo privacy changes', '<p>Privacy switches carry practical trade-offs: blocking location breaks apps or time-zone auto-detection that rely on location services; turning off Defender sample submission limits cloud-assisted sample checks; and disabling background apps can silence Store app notifications.</p><p>Preview changes first with <a href="../how-to-use-gonix/" data-track-doc>how to use Gonix</a> (<code>-DryRun</code>), review <a href="../windows-11-optimization-guide/" data-track-doc>the Windows 11 optimization guide</a>, and revert any recorded batch or setting anytime via <a href="../how-to-reverse-gonix-settings/" data-track-doc>how to reverse Gonix settings</a>.</p>']
    ]
  },
  es: {
    slug: 'privacidad-y-telemetria-en-windows',
    title: 'Privacidad y telemetría en Windows',
    description: 'Entendé los niveles de datos de diagnóstico en Windows 11, qué cambian realmente los ajustes de privacidad de Gonix v1.1.0, sus límites y la separación entre app y sitio web.',
    intro: 'Ajustar la privacidad en Windows 11 reduce datos de diagnóstico opcionales, sugerencias y señales de seguimiento, pero no vuelve al sistema completamente silencioso ni garantiza privacidad absoluta.',
    sections: [
      ['windows-telemetry-levels', 'Cómo funcionan los niveles de diagnóstico en Windows 11', '<p>Microsoft divide los datos de diagnóstico de Windows en niveles documentados dentro de Configuración (<strong>Privacidad y seguridad → Diagnósticos y comentarios</strong>) y directivas de grupo (<code>AllowTelemetry</code>):</p><ul><li><strong>Obligatorios (valor <code>1</code>):</strong> envían datos básicos del dispositivo, capacidades y fiabilidad necesarios para mantener Windows seguro y actualizado.</li><li><strong>Opcionales (valor <code>3</code>):</strong> suman estado del dispositivo, actividad de aplicaciones o navegación y volcados de fallos ampliados que pueden incluir fragmentos de archivos abiertos. Desactivarlos no impide las actualizaciones de seguridad habituales.</li><li><strong>Desactivados (valor <code>0</code>):</strong> solo se admite en Windows Enterprise, Education y Server; en Windows Home y Pro, el valor <code>0</code> se comporta como Obligatorios (<code>1</code>).</li></ul><p>Aun reduciendo al mínimo los datos de diagnóstico, Windows Update, Microsoft Store, Defender y las cuentas de Microsoft conectadas siguen comunicándose con sus servicios.</p>'],
      ['gonix-privacy-settings', 'Qué cambia Gonix v1.1.0 y cuáles son sus límites reales', '<p>Gonix v1.1.0 ofrece ajustes de privacidad aplicables uno por uno o mediante los perfiles <strong>Recomendado</strong> (básicos de riesgo bajo) y <strong>Privacidad total</strong> (15 ajustes):</p><ul><li><strong>Ajustes de riesgo bajo:</strong> fija <code>AllowTelemetry</code> en <code>1</code> (Obligatorios), quita sugerencias del Inicio e instalación silenciosa de apps sugeridas, oculta Widgets y Bing en la búsqueda, desactiva el ID de publicidad, experiencias personalizadas, voz en línea, solicitudes de comentarios, historial de actividad y directivas de Copilot y Recall cuando corresponden.</li><li><strong>Ajustes de riesgo medio:</strong> bloquea el acceso a la ubicación (<code>DisableLocation = 1</code>) y desactiva el envío automático de muestras de Windows Defender (<code>SubmitSamplesConsent = 2</code>) en Privacidad total; la categoría Sistema incluye además el ajuste separado del servicio <code>DiagTrack</code>.</li></ul><p>Las políticas de trabajo o estudio prevalecen sobre el registro local, y las actualizaciones importantes de Windows pueden restablecer preferencias.</p>'],
      ['gonix-app-vs-website', 'Privacidad de la aplicación Gonix frente al sitio web', '<p>Conviene distinguir los ajustes del sistema Windows del funcionamiento propio de Gonix:</p><ul><li><strong>Aplicación de escritorio:</strong> guarda el registro de operaciones y el historial de reversión de forma local en <code>%ProgramData%\\Gonix</code>, y el idioma elegido en <code>%APPDATA%\\Gonix\\settings.json</code>. <code>-Diagnostics</code> permanece local salvo que decidas guardarlo y compartirlo; revisá siempre informes y configuraciones antes de enviarlos.</li><li><strong>Sitio web de Gonix:</strong> Google Analytics se carga únicamente cuando aceptás las estadísticas en el aviso de consentimiento, con funciones publicitarias desactivadas. Las estadísticas públicas del repositorio se consultan en GitHub de forma independiente. Leé la <a href="../../privacidad/" data-track-doc>política de privacidad del sitio</a>.</li></ul>'],
      ['risks-and-reversibility', 'Contrapartidas y cómo deshacer ajustes de privacidad', '<p>Cada recorte de privacidad tiene efectos prácticos: bloquear la ubicación impide que apps o la zona horaria automática usen servicios de ubicación; desactivar el envío de muestras de Defender limita comprobaciones asistidas en la nube; y bloquear apps en segundo plano puede detener notificaciones de apps de la Tienda.</p><p>Simulá primero los cambios siguiendo <a href="../como-usar-gonix/" data-track-doc>cómo usar Gonix</a> (<code>-DryRun</code>), revisá la <a href="../guia-de-optimizacion-windows-11/" data-track-doc>guía de optimización de Windows 11</a> y revertí cualquier lote o ajuste desde <a href="../como-revertir-ajustes-de-gonix/" data-track-doc>cómo revertir ajustes de Gonix</a>.</p>']
    ]
  }
},
{
  reviewed: '2026-12-12',
  references: {
    en: [
      [docs.gamingPerf, 'Microsoft Support · Device Security in the Windows Security app'],
      [docs.coreParking, 'Microsoft Learn · Options for Core Parking (CPMinCores)'],
      [docs.tcpOptions, 'Microsoft Learn · IPPROTO_TCP socket options (TCP_NODELAY)'],
      [docs.scheduling, 'Microsoft Learn · Thread scheduling priorities'],
      [repo + '/blob/v1.1.0/BENCHMARKS.md', 'GitHub · Gonix v1.1.0 measurement protocol (BENCHMARKS.md)']
    ],
    es: [
      [docs.gamingPerf, 'Soporte técnico de Microsoft · Seguridad del dispositivo en Seguridad de Windows'],
      [docs.coreParking, 'Microsoft Learn · Opciones de Core Parking (CPMinCores)'],
      [docs.tcpOptions, 'Microsoft Learn · Opciones de socket IPPROTO_TCP (TCP_NODELAY)'],
      [docs.scheduling, 'Microsoft Learn · Prioridades de planificación de hilos'],
      [repo + '/blob/v1.1.0/BENCHMARKS.md', 'GitHub · Protocolo de medición de Gonix v1.1.0 (BENCHMARKS.md)']
    ]
  },
  en: {
    slug: 'windows-gaming-optimization-myths-and-reality',
    title: 'Windows gaming optimization: myths and reality',
    description: 'Separate Windows gaming myths from verifiable system controls, use Gonix v1.1.0’s read-only Gaming Assistant, and measure FPS, 1% lows, and frame times properly.',
    intro: 'Real gaming stability comes from hardware headroom, drivers, thermals, and clean baselines—not miracle registry scripts claiming guaranteed FPS boosts.',
    sections: [
      ['myths-vs-reality', 'Common gaming myths vs. what limits performance', '<p>Many Windows guides promise instant FPS jumps from one-click scripts. In practice, frame rates and stutter depend primarily on GPU/CPU bottlenecks, memory configuration, cooling, and in-game settings:</p><ul><li><strong>Myth: “Disabling dozens of services boosts FPS everywhere.”</strong> Stopping arbitrary background services rarely moves GPU-bound frame rates and can break Store apps, audio, or updates.</li><li><strong>Myth: “Every network or priority tweak reduces ping and stutter.”</strong> Winsock <code>TCP_NODELAY</code> controls Nagle for a TCP socket; Gonix writes experimental per-interface registry values instead. Neither proves a latency improvement. <code>NetworkThrottlingIndex</code> and <code>Win32PrioritySeparation</code> document OS scheduling or socket behavior, not universal latency wins across modern games.</li><li><strong>Myth: “Higher power plans help every CPU.”</strong> Laptops and dual-CCD Ryzen 9 X3D systems can suffer higher heat or scheduling regressions if forced out of balanced behavior, which is why Gonix v1.1.0 automatically skips Ultimate Performance and Core Parking overrides on those machines.</li></ul>'],
      ['verifiable-windows-features', 'Verifiable Windows controls and Gonix v1.1.0’s Gaming Assistant', '<p>In Gonix v1.1.0, menu option <strong>3 · Gaming recommendations</strong> is a read-only diagnostic view of what Windows reports: PC type, detected GPUs, Game Mode, GameDVR background capture, Hardware-accelerated GPU scheduling (HAGS), active power plan, and detected RAM module count.</p><ul><li><strong>Per-game GPU preference (dual-GPU laptops):</strong> on a laptop with more than one detected GPU, pressing <strong>G</strong> sets Windows’ high-performance GPU preference for a chosen <code>.exe</code>. It does not install drivers or override every driver-level decision, and it is recorded in undo history.</li><li><strong>Security trade-offs:</strong> Disabling Memory Integrity reduces protection against malicious drivers; disabling Virtual Machine Platform can prevent virtualization-dependent features from working; keep these protections enabled; do not disable security features just to chase FPS.</li></ul>'],
      ['how-to-measure', 'How to measure FPS, frame times, and stability', '<p>Gonix’s <code>-Diagnostics</code> command samples only CPU and memory; it does not measure FPS. To verify whether any Windows change helps a specific game, follow <a href="' + repo + '/blob/v1.1.0/BENCHMARKS.md">BENCHMARKS.md</a>:</p><ul><li><strong>Lock the test conditions:</strong> keep the same game version, scene or built-in benchmark, resolution, graphics preset, frame-rate cap, and shader-cache state.</li><li><strong>Measure frame times, not just averages:</strong> use a frame-time tool to capture average FPS, <strong>1% lows</strong> (stating how percentiles are calculated), and frametime spikes across repeated runs.</li><li><strong>Change one variable at a time:</strong> save a baseline with <code>.\\Gonix.ps1 -Diagnostics &gt; before.json</code>, restart when required, repeat runs (alternating order when possible), and watch temperatures alongside FPS.</li></ul>'],
      ['safe-next-steps', 'Keep gaming changes reversible', '<p>Combine this measurement discipline with <a href="../windows-11-optimization-guide/" data-track-doc>the Windows 11 optimization guide</a>, <a href="../how-to-use-gonix/" data-track-doc>how to use Gonix</a>, and <a href="../how-to-reverse-gonix-settings/" data-track-doc>how to reverse Gonix settings</a>.</p>']
    ]
  },
  es: {
    slug: 'optimizacion-gaming-windows-mitos-y-realidad',
    title: 'Optimización gaming en Windows: mitos y realidad',
    description: 'Separá los mitos de FPS de los controles verificables de Windows, usá el Asistente Gaming de solo lectura de Gonix v1.1.0 y medí FPS, 1% lows y frametimes con rigor.',
    intro: 'La estabilidad real en juegos depende del margen del hardware, los controladores, la temperatura y una línea base limpia, no de scripts que prometen aumentos automáticos de FPS.',
    sections: [
      ['myths-vs-reality', 'Mitos habituales frente a lo que realmente limita un juego', '<p>Muchas guías prometen saltos inmediatos de FPS con un solo script. En la práctica, el rendimiento y los tirones dependen sobre todo del cuello de botella entre GPU y CPU, la RAM, la refrigeración y los ajustes propios del juego:</p><ul><li><strong>Mito: “Desactivar decenas de servicios sube los FPS en todos lados.”</strong> Detener servicios sin criterio rara vez mejora un juego limitado por GPU y puede romper apps de la Tienda, audio o actualizaciones.</li><li><strong>Mito: “Cualquier ajuste de red o prioridad baja el ping y elimina tirones.”</strong> <code>TCP_NODELAY</code> controla Nagle en un socket TCP; Gonix escribe valores experimentales por interfaz. Eso no demuestra una reducción de latencia. <code>NetworkThrottlingIndex</code> y <code>Win32PrioritySeparation</code> tampoco garantizan mejoras en juegos actuales.</li><li><strong>Mito: “Forzar energía máxima siempre rinde más.”</strong> En notebooks y ciertos Ryzen 9 X3D de dos CCD puede empeorar temperatura o planificación, motivo por el cual Gonix v1.1.0 omite automáticamente Máximo rendimiento y Core Parking en esos equipos.</li></ul>'],
      ['verifiable-windows-features', 'Controles verificables y Asistente Gaming de Gonix v1.1.0', '<p>En Gonix v1.1.0, la opción <strong>3 · Ver recomendaciones para juegos</strong> muestra en solo lectura lo que informa Windows: tipo de equipo, GPU detectadas, Modo Juego, captura en segundo plano (GameDVR), HAGS, plan de energía activo y cantidad de módulos de RAM detectados.</p><ul><li><strong>Preferencia de GPU por juego (notebooks con doble GPU):</strong> si la notebook tiene más de una GPU detectada, la tecla <strong>G</strong> guarda la preferencia de alto rendimiento de Windows para un <code>.exe</code> concreto. No instala controladores ni garantiza qué adaptador elegirá cada fabricante, y queda registrada en el historial de reversión.</li><li><strong>Límites de seguridad:</strong> Desactivar Integridad de memoria reduce la protección contra controladores maliciosos; desactivar Plataforma de máquina virtual puede impedir funciones que dependen de virtualización; mantené estas protecciones activas; no las desactives solo para buscar más FPS.</li></ul>'],
      ['how-to-measure', 'Cómo medir FPS, frametimes y estabilidad correctamente', '<p><code>-Diagnostics</code> en Gonix toma únicamente muestras de CPU y memoria; no mide FPS. Para comprobar si un ajuste mejora un juego concreto, aplicá el protocolo de <a href="' + repo + '/blob/v1.1.0/BENCHMARKS.md">BENCHMARKS.md</a>:</p><ul><li><strong>Fijá las condiciones de prueba:</strong> usá la misma versión del juego, escena o benchmark, resolución, calidad, límite de FPS y estado equivalente de caché de shaders.</li><li><strong>Medí tiempos por cuadro, no solo el promedio:</strong> registrá FPS promedio, <strong>1% lows</strong> (indicando cómo calculaste el percentil) y picos de frametime en varias pasadas.</li><li><strong>Cambiá una variable por vez:</strong> guardá una referencia con <code>.\\Gonix.ps1 -Diagnostics &gt; before.json</code>, reiniciá cuando haga falta, repetí las mediciones (alternando el orden si podés) y vigilá temperatura y consumo junto con los cuadros.</li></ul>'],
      ['safe-next-steps', 'Mantené todos los cambios reversibles', '<p>Complementá estas mediciones con la <a href="../guia-de-optimizacion-windows-11/" data-track-doc>guía de optimización de Windows 11</a>, <a href="../como-usar-gonix/" data-track-doc>cómo usar Gonix</a> y <a href="../como-revertir-ajustes-de-gonix/" data-track-doc>cómo revertir ajustes de Gonix</a>.</p>']
    ]
  }
},
{
  "reviewed": "2026-12-12",
  "references": {
    "en": [
      [
        "https://learn.microsoft.com/en-us/windows/package-manager/winget/",
        "Microsoft Learn · Windows Package Manager"
      ],
      [
        "https://learn.microsoft.com/en-us/windows/package-manager/winget/search",
        "Microsoft Learn · Search"
      ],
      [
        "https://learn.microsoft.com/en-us/windows/package-manager/winget/show",
        "Microsoft Learn · Show package details"
      ],
      [
        "https://learn.microsoft.com/en-us/windows/package-manager/winget/install",
        "Microsoft Learn · Install"
      ],
      [
        "https://learn.microsoft.com/en-us/windows/package-manager/winget/upgrade",
        "Microsoft Learn · Upgrade"
      ],
      [
        "https://learn.microsoft.com/en-us/windows/package-manager/winget/uninstall",
        "Microsoft Learn · Uninstall"
      ],
      [
        "https://github.com/ggonn-arg/gonix/blob/v1.1.0/tweaks/apps.json",
        "GitHub · Gonix v1.1.0 application catalog"
      ]
    ],
    "es": [
      [
        "https://learn.microsoft.com/en-us/windows/package-manager/winget/",
        "Microsoft Learn · Administrador de paquetes de Windows"
      ],
      [
        "https://learn.microsoft.com/en-us/windows/package-manager/winget/search",
        "Microsoft Learn · Buscar paquetes"
      ],
      [
        "https://learn.microsoft.com/en-us/windows/package-manager/winget/show",
        "Microsoft Learn · Consultar detalles"
      ],
      [
        "https://learn.microsoft.com/en-us/windows/package-manager/winget/install",
        "Microsoft Learn · Instalar"
      ],
      [
        "https://learn.microsoft.com/en-us/windows/package-manager/winget/upgrade",
        "Microsoft Learn · Actualizar"
      ],
      [
        "https://learn.microsoft.com/en-us/windows/package-manager/winget/uninstall",
        "Microsoft Learn · Desinstalar"
      ],
      [
        "https://github.com/ggonn-arg/gonix/blob/v1.1.0/tweaks/apps.json",
        "GitHub · Catálogo de aplicaciones de Gonix v1.1.0"
      ]
    ]
  },
  "en": {
    "slug": "managing-applications-with-winget",
    "title": "Managing applications with WinGet",
    "description": "Learn to inspect, install, update and remove Windows applications with WinGet, and understand how Gonix v1.1.0 uses its app catalog.",
    "intro": "WinGet is the Windows Package Manager command-line client. Start by identifying an application precisely rather than installing everything in a list. The commands below are examples, not actions Gonix has already performed on your PC.",
    "sections": [
      [
        "check-winget",
        "Check that WinGet is available",
        "<p>Open Windows Terminal or PowerShell as your regular user. WinGet is delivered with App Installer on supported Windows systems; availability can depend on the edition, installation and organization policies.</p><pre><code>winget --version\nwinget source list</code></pre><p>If the command is missing, check App Installer using Microsoft’s official instructions. Do not download an unofficial replacement. Some installers request administrator privileges through UAC; do not elevate the entire session merely to search for a package.</p>"
      ],
      [
        "search-and-inspect",
        "Find the exact package before installing",
        "<p>For example, Microsoft PowerToys appears in the published Gonix v1.1.0 catalog. First verify that its package ID is still present in your current WinGet source:</p><pre><code>winget search --id Microsoft.PowerToys --exact --source winget\nwinget show --id Microsoft.PowerToys --exact --source winget</code></pre><p>Check the publisher, version, source and installer details before proceeding. The ID and source filters help prevent selecting a similarly named package. A package listed in the historical Gonix catalog is not proof of current availability or of a publisher’s trustworthiness.</p>"
      ],
      [
        "install-one",
        "Install only the application you selected",
        "<p>If the search returns the intended package and you actually want to install it, run:</p><pre><code>winget install --id Microsoft.PowerToys --exact --source winget</code></pre><p>Review license terms and installer prompts, and save open work first. If the download or integrity check fails, stop and investigate; do not bypass hash validation. Installation behavior, supported architectures and required permissions depend on the selected package.</p>"
      ],
      [
        "review-updates",
        "Review updates before applying them",
        "<p>List available upgrades first, then choose one you recognize:</p><pre><code>winget upgrade\nwinget upgrade --id Microsoft.PowerToys --exact</code></pre><p>A package with an unknown installed version or a custom installer may need separate handling. Avoid upgrading everything unattended on a machine used for work or gaming: an update can change settings, require a restart or affect compatibility.</p>"
      ],
      [
        "uninstall-and-recovery",
        "Remove an application and understand recovery",
        "<p>Check installed applications and confirm the exact match before removing anything:</p><pre><code>winget list --id Microsoft.PowerToys --exact\nwinget uninstall --id Microsoft.PowerToys --exact</code></pre><p>Uninstalling is not a backup. An uninstaller may remove application data, and reinstalling might not restore settings or a previous version. Export important configurations first. Gonix’s tweak history does not automatically undo WinGet installations or uninstallations.</p>"
      ],
      [
        "gonix-catalog",
        "How the Gonix catalog fits into this workflow",
        "<p>In v1.1.0, main menu option 4 opens application management. The published catalog contains 55 application entries. Treat it as a curated selection rather than a live package inventory: check current sources before using it, and review individual choices instead of assuming every installer is necessary or available.</p><p>For built-in Windows apps, see <a href=\"../how-to-safely-debloat-windows-11/\" data-track-doc>safe Windows 11 debloating</a>. For Gonix navigation and recovery, see <a href=\"../how-to-use-gonix/\" data-track-doc>how to use Gonix</a> and <a href=\"../how-to-reverse-gonix-settings/\" data-track-doc>how to reverse Gonix settings</a>.</p>"
      ]
    ]
  },
  "es": {
    "slug": "administrar-aplicaciones-con-winget",
    "title": "Administrar aplicaciones con WinGet",
    "description": "Aprendé a revisar, instalar, actualizar y quitar aplicaciones con WinGet, y conocé cómo Gonix v1.1.0 utiliza su catálogo.",
    "intro": "WinGet es el cliente de línea de comandos del administrador de paquetes de Windows. Empezá por identificar una aplicación con precisión en vez de instalar todo un listado. Los comandos siguientes son ejemplos, no operaciones que Gonix ya haya realizado en tu PC.",
    "sections": [
      [
        "check-winget",
        "Comprobá que WinGet esté disponible",
        "<p>Abrí Windows Terminal o PowerShell con tu usuario habitual. WinGet se distribuye con el Instalador de aplicaciones en sistemas Windows compatibles; su disponibilidad depende de la edición, la instalación y las políticas de la organización.</p><pre><code>winget --version\nwinget source list</code></pre><p>Si falta el comando, revisá el Instalador de aplicaciones siguiendo las instrucciones oficiales de Microsoft. No descargues sustitutos no oficiales. Algunos instaladores solicitan privilegios de administrador mediante UAC; no eleves toda la sesión solo para buscar un paquete.</p>"
      ],
      [
        "search-and-inspect",
        "Encontrá el paquete exacto antes de instalar",
        "<p>Por ejemplo, Microsoft PowerToys figura en el catálogo publicado de Gonix v1.1.0. Primero verificá que su identificador siga disponible en el origen actual de WinGet:</p><pre><code>winget search --id Microsoft.PowerToys --exact --source winget\nwinget show --id Microsoft.PowerToys --exact --source winget</code></pre><p>Revisá el publicador, la versión, el origen y los datos del instalador. Los filtros de ID y origen ayudan a evitar paquetes con nombres parecidos. Que una app figure en el catálogo histórico de Gonix no demuestra que siga disponible ni que su publicador sea confiable.</p>"
      ],
      [
        "install-one",
        "Instalá solo la aplicación que elegiste",
        "<p>Si la búsqueda devuelve el paquete correcto y realmente querés instalarlo, ejecutá:</p><pre><code>winget install --id Microsoft.PowerToys --exact --source winget</code></pre><p>Revisá los términos de licencia y los avisos del instalador, y guardá primero tu trabajo. Si falla la descarga o la comprobación de integridad, detenete e investigá; no omitas la validación de hashes. El comportamiento, las arquitecturas compatibles y los permisos dependen del paquete seleccionado.</p>"
      ],
      [
        "review-updates",
        "Revisá las actualizaciones antes de aplicarlas",
        "<p>Listá primero las actualizaciones disponibles y elegí una que reconozcas:</p><pre><code>winget upgrade\nwinget upgrade --id Microsoft.PowerToys --exact</code></pre><p>Un paquete con versión instalada desconocida o instalador personalizado puede requerir un procedimiento separado. Evitá actualizar todo sin supervisión en una PC de trabajo o gaming: una actualización puede cambiar preferencias, exigir un reinicio o afectar la compatibilidad.</p>"
      ],
      [
        "uninstall-and-recovery",
        "Quitá una aplicación y entendé cómo recuperarla",
        "<p>Comprobá qué aplicaciones están instaladas y confirmá la coincidencia exacta antes de eliminar algo:</p><pre><code>winget list --id Microsoft.PowerToys --exact\nwinget uninstall --id Microsoft.PowerToys --exact</code></pre><p>Desinstalar no es hacer una copia de seguridad. Un desinstalador puede eliminar datos de la aplicación y reinstalarla podría no recuperar sus preferencias ni su versión anterior. Exportá las configuraciones importantes primero. El historial de ajustes de Gonix no revierte automáticamente instalaciones o desinstalaciones de WinGet.</p>"
      ],
      [
        "gonix-catalog",
        "Cómo encaja el catálogo de Gonix en este flujo",
        "<p>En v1.1.0, la opción 4 del menú principal abre la administración de aplicaciones. El catálogo publicado contiene 55 entradas. Tomalo como una selección y no como un inventario en vivo: verificá los orígenes actuales y revisá las apps individualmente, sin asumir que todos los instaladores son necesarios o están disponibles.</p><p>Para aplicaciones integradas de Windows, consultá <a href=\"../como-eliminar-bloatware-windows-11-seguridad/\" data-track-doc>cómo quitar bloatware con cautela</a>. Para navegación y recuperación, consultá <a href=\"../como-usar-gonix/\" data-track-doc>cómo usar Gonix</a> y <a href=\"../como-revertir-ajustes-de-gonix/\" data-track-doc>cómo revertir ajustes de Gonix</a>.</p>"
      ]
    ]
  }
},
{
  "reviewed": "2026-12-12",
  "references": {
    "en": [
      [
        "https://github.com/ggonn-arg/gonix/blob/v1.1.0/profiles/recomendado.json",
        "Recommended / Recomendado"
      ],
      [
        "https://github.com/ggonn-arg/gonix/blob/v1.1.0/profiles/oficina.json",
        "Office / Oficina"
      ],
      [
        "https://github.com/ggonn-arg/gonix/blob/v1.1.0/profiles/notebook.json",
        "Laptop / Notebook"
      ],
      [
        "https://github.com/ggonn-arg/gonix/blob/v1.1.0/profiles/gaming.json",
        "Gaming"
      ],
      [
        "https://github.com/ggonn-arg/gonix/blob/v1.1.0/profiles/gaming-avanzado.json",
        "Advanced gaming / Gaming avanzado"
      ],
      [
        "https://github.com/ggonn-arg/gonix/blob/v1.1.0/profiles/privacidad-total.json",
        "Total privacy / Privacidad total"
      ],
      [
        "https://github.com/ggonn-arg/gonix/blob/v1.1.0/BENCHMARKS.md",
        "Gonix v1.1.0 · Measurement protocol / Protocolo de medición"
      ],
      [
        "https://learn.microsoft.com/en-us/windows-hardware/customize/power-settings/options-for-core-parking-cpmincores",
        "Microsoft Learn · Core Parking"
      ],
      [
        "https://learn.microsoft.com/en-us/windows/privacy/configure-windows-diagnostic-data-in-your-organization",
        "Microsoft Learn · Windows diagnostic data"
      ]
    ],
    "es": [
      [
        "https://github.com/ggonn-arg/gonix/blob/v1.1.0/profiles/recomendado.json",
        "Recommended / Recomendado"
      ],
      [
        "https://github.com/ggonn-arg/gonix/blob/v1.1.0/profiles/oficina.json",
        "Office / Oficina"
      ],
      [
        "https://github.com/ggonn-arg/gonix/blob/v1.1.0/profiles/notebook.json",
        "Laptop / Notebook"
      ],
      [
        "https://github.com/ggonn-arg/gonix/blob/v1.1.0/profiles/gaming.json",
        "Gaming"
      ],
      [
        "https://github.com/ggonn-arg/gonix/blob/v1.1.0/profiles/gaming-avanzado.json",
        "Advanced gaming / Gaming avanzado"
      ],
      [
        "https://github.com/ggonn-arg/gonix/blob/v1.1.0/profiles/privacidad-total.json",
        "Total privacy / Privacidad total"
      ],
      [
        "https://github.com/ggonn-arg/gonix/blob/v1.1.0/BENCHMARKS.md",
        "Gonix v1.1.0 · Measurement protocol / Protocolo de medición"
      ],
      [
        "https://learn.microsoft.com/en-us/windows-hardware/customize/power-settings/options-for-core-parking-cpmincores",
        "Microsoft Learn · Core Parking"
      ],
      [
        "https://learn.microsoft.com/en-us/windows/privacy/configure-windows-diagnostic-data-in-your-organization",
        "Microsoft Learn · Windows diagnostic data"
      ]
    ]
  },
  "en": {
    "slug": "understanding-gonix-optimization-profiles",
    "title": "Understanding Gonix optimization profiles",
    "description": "Compare the six Gonix v1.1.0 profiles, their exact IDs, tweak counts, practical trade-offs and preview and recovery options.",
    "intro": "A Gonix profile is a predefined list of tweak IDs, not a measured performance score. Choose the smallest set that solves your actual problem. The counts here come from the six JSON profiles in v1.1.0 and describe listed entries, not guaranteed successful changes.",
    "sections": [
      [
        "compare-profiles",
        "Compare the six profiles in v1.1.0",
        "<ul><li><strong>Recommended (<code>recomendado</code>, 10):</strong> reduces suggestions and advertising-related settings and adds file extensions and End Task. No forced power or CPU scheduling changes.</li><li><strong>Office (<code>oficina</code>, 13):</strong> Recommended plus activity history, startup delay and Edge background changes; background behavior may change.</li><li><strong>Laptop (<code>notebook</code>, 12):</strong> Recommended plus background apps and Edge background restrictions. Hibernation is retained, and no high-power plan is forced. Notifications may be affected.</li><li><strong>Gaming (<code>gaming</code>, 19):</strong> Recommended plus Game Mode, GameDVR, background apps, mouse acceleration, experimental Nagle values, network throttling, USB selective suspend on AC, HAGS and Edge background changes.</li><li><strong>Advanced gaming (<code>gaming-avanzado</code>, 23):</strong> Gaming plus Ultimate Performance, Core Parking, foreground scheduling and fullscreen optimization adjustments. These four additional settings are marked high risk.</li><li><strong>Total privacy (<code>privacidad-total</code>, 15):</strong> targets Windows diagnostic data, suggestions, widgets, background apps, Copilot, Recall where applicable, speech, activity, location and Defender sample submission. It is not a guarantee of anonymity or zero telemetry.</li></ul>"
      ],
      [
        "choose-by-need",
        "Choose by workload, not by the highest count",
        "<p>For a general desktop, inspect Recommended first. Office and Laptop add different restrictions, so choose according to your actual notification, browser and battery needs. Gaming changes more than graphics settings: capture, mouse behavior, background processes and network behavior can also change.</p><p>Advanced gaming is intended for desktop experimentation, not a universal upgrade. Gonix skips certain power changes on laptops and designated dual-CCD Ryzen 9 X3D systems; actual applicability also depends on the hardware and Windows. Total privacy can interfere with maps, automatic time zone, device-location features, voice services and Defender sample analysis. Keep security protections enabled and prefer individual low-risk adjustments.</p>"
      ],
      [
        "preview-profile",
        "Preview the exact profile without applying it",
        "<p>From the extracted v1.1.0 folder, use Windows PowerShell to inspect a profile before elevating or applying changes:</p><pre><code>.\\Gonix.ps1 -DryRun -Profile recomendado\n.\\Gonix.ps1 -DryRun -Profile gaming</code></pre><p>The IDs stay the same in either interface language. Preview output is not a benchmark and does not guarantee that a tweak will be applicable or succeed later. In the interactive program, option 1 lists profiles; option 2 lets you inspect individual settings instead.</p>"
      ],
      [
        "apply-and-measure",
        "Apply only after reviewing the effects",
        "<p>Save your work, back up important files and check whether System Protection can create a restore point. Record your baseline, then apply only the chosen settings with the program’s confirmation. Reboot or sign out when the relevant tweak requires it. Change one variable at a time when comparing performance; a profile with 23 entries is not necessarily better than one with 10.</p><p>See <a href=\"../windows-gaming-optimization-myths-and-reality/\" data-track-doc>gaming measurement guidance</a> and <a href=\"../windows-11-optimization-guide/\" data-track-doc>the Windows optimization guide</a>.</p>"
      ],
      [
        "switch-and-undo",
        "Switching profiles is not resetting Windows",
        "<p>Profiles list settings to apply; choosing another profile is not a promise to remove settings absent from its list. Inspect your existing history and undo the prior batch when needed before applying a different selection. Some settings may have been skipped, failed or changed externally, so check the actual state afterward.</p><p>Use <a href=\"../how-to-reverse-gonix-settings/\" data-track-doc>the recovery guide</a> for recorded changes and <a href=\"../windows-privacy-and-telemetry/\" data-track-doc>the privacy guide</a> for privacy limits. Avoid assuming that the profile name alone describes the final state of your computer.</p>"
      ]
    ]
  },
  "es": {
    "slug": "entender-perfiles-de-optimizacion-gonix",
    "title": "Entender los perfiles de optimización de Gonix",
    "description": "Compará los seis perfiles de Gonix v1.1.0, sus IDs exactos, cantidad de ajustes, contrapartidas, simulación y opciones de reversión.",
    "intro": "Un perfil de Gonix es una lista predefinida de IDs de ajustes, no una puntuación de rendimiento medida. Elegí el conjunto más pequeño que resuelva tu necesidad. Las cantidades provienen de los seis JSON de v1.1.0 y describen entradas de las listas, no cambios aplicados con éxito garantizado.",
    "sections": [
      [
        "compare-profiles",
        "Compará los seis perfiles de v1.1.0",
        "<ul><li><strong>Recomendado (<code>recomendado</code>, 10):</strong> reduce sugerencias y ajustes relacionados con publicidad, muestra extensiones de archivo y habilita Finalizar tarea. No fuerza cambios de energía ni de planificación de CPU.</li><li><strong>Oficina (<code>oficina</code>, 13):</strong> Recomendado más historial de actividad, demora de inicio y cambios de Edge en segundo plano; el comportamiento de fondo puede cambiar.</li><li><strong>Notebook (<code>notebook</code>, 12):</strong> Recomendado más restricciones de apps y Edge en segundo plano. Mantiene la hibernación y no fuerza planes de alto consumo. Puede afectar notificaciones.</li><li><strong>Gaming (<code>gaming</code>, 19):</strong> Recomendado más Modo Juego, GameDVR, apps de fondo, aceleración del mouse, valores experimentales de Nagle, limitación de red, suspensión selectiva USB con corriente, HAGS y Edge de fondo.</li><li><strong>Gaming avanzado (<code>gaming-avanzado</code>, 23):</strong> Gaming más Máximo rendimiento, Core Parking, planificación del primer plano y optimizaciones de pantalla completa. Esos cuatro ajustes adicionales están marcados como de riesgo alto.</li><li><strong>Privacidad total (<code>privacidad-total</code>, 15):</strong> aborda diagnóstico de Windows, sugerencias, widgets, apps de fondo, Copilot, Recall cuando corresponde, voz, actividad, ubicación y envío de muestras de Defender. No garantiza anonimato ni telemetría cero.</li></ul>"
      ],
      [
        "choose-by-need",
        "Elegí según el uso, no por la mayor cantidad",
        "<p>Para una PC de uso general, revisá primero Recomendado. Oficina y Notebook agregan restricciones distintas: elegí según tus necesidades de notificaciones, navegador y batería. Gaming cambia más que la configuración gráfica: también puede cambiar captura, mouse, procesos de fondo y red.</p><p>Gaming avanzado está pensado para experimentar en escritorio, no como mejora universal. Gonix omite ciertos ajustes de energía en notebooks y determinados Ryzen 9 X3D de dos CCD; la aplicabilidad también depende del hardware y Windows. Privacidad total puede afectar mapas, zona horaria automática, funciones de ubicación, servicios de voz y análisis de muestras de Defender. Mantené las protecciones de seguridad activas y preferí ajustes individuales de bajo riesgo.</p>"
      ],
      [
        "preview-profile",
        "Simulá el perfil exacto sin aplicarlo",
        "<p>Desde la carpeta extraída de v1.1.0, utilizá Windows PowerShell para revisar el perfil antes de elevar permisos o aplicar cambios:</p><pre><code>.\\Gonix.ps1 -DryRun -Profile recomendado\n.\\Gonix.ps1 -DryRun -Profile gaming</code></pre><p>Los IDs no cambian con el idioma de la interfaz. La simulación no es un benchmark ni garantiza que un ajuste sea aplicable o funcione después. En el programa interactivo, la opción 1 lista perfiles y la opción 2 permite revisar ajustes individuales.</p>"
      ],
      [
        "apply-and-measure",
        "Aplicá únicamente después de revisar los efectos",
        "<p>Guardá tu trabajo, respaldá archivos importantes y comprobá si Protección del sistema puede crear un punto de restauración. Registrá la línea base y aplicá solamente los ajustes elegidos con la confirmación del programa. Reiniciá o cerrá sesión cuando el ajuste lo requiera. Cambiá una variable por vez al comparar rendimiento; un perfil de 23 entradas no es necesariamente mejor que uno de 10.</p><p>Consultá <a href=\"../optimizacion-gaming-windows-mitos-y-realidad/\" data-track-doc>cómo medir el rendimiento gaming</a> y <a href=\"../guia-de-optimizacion-windows-11/\" data-track-doc>la guía de optimización de Windows</a>.</p>"
      ],
      [
        "switch-and-undo",
        "Cambiar de perfil no equivale a restablecer Windows",
        "<p>Los perfiles enumeran ajustes que se aplican; elegir otro no garantiza eliminar los ajustes que no aparecen en su lista. Revisá el historial existente y revertí el lote anterior cuando corresponda antes de aplicar una selección diferente. Algunos ajustes pueden haberse omitido, fallado o cambiado externamente: comprobá el estado real después.</p><p>Usá <a href=\"../como-revertir-ajustes-de-gonix/\" data-track-doc>la guía de reversión</a> para los cambios registrados y <a href=\"../privacidad-y-telemetria-en-windows/\" data-track-doc>la guía de privacidad</a> para entender sus límites. No supongas que el nombre del perfil describe por sí solo el estado final de tu equipo.</p>"
      ]
    ]
  }
}
];

// C5: automation, software security and recovery (bilingual).
articles.push(...[
  {
    "reviewed": "2026-12-12",
    "references": {
      "en": [
        [
          "https://github.com/ggonn-arg/gonix/blob/f63f448dc9fd39d3dceff5a7bc6b957caefa1078/Gonix.ps1",
          "Gonix · Published parameter sets"
        ],
        [
          "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.security/get-executionpolicy?view=powershell-5.1",
          "Microsoft Learn · Execution policy scopes"
        ],
        [
          "https://github.com/ggonn-arg/gonix/blob/f63f448dc9fd39d3dceff5a7bc6b957caefa1078/BENCHMARKS.md",
          "Gonix · Measurement protocol"
        ]
      ],
      "es": [
        [
          "https://github.com/ggonn-arg/gonix/blob/f63f448dc9fd39d3dceff5a7bc6b957caefa1078/Gonix.ps1",
          "Gonix · Conjuntos de parámetros publicados"
        ],
        [
          "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.security/get-executionpolicy?view=powershell-5.1",
          "Microsoft Learn · Ámbitos de directivas de ejecución"
        ],
        [
          "https://github.com/ggonn-arg/gonix/blob/f63f448dc9fd39d3dceff5a7bc6b957caefa1078/BENCHMARKS.md",
          "Gonix · Protocolo de medición"
        ]
      ]
    },
    "en": {
      "slug": "windows-automation-with-powershell",
      "title": "Windows automation with PowerShell: a cautious Gonix workflow",
      "description": "Learn to inspect, preview and document Windows settings with PowerShell 5.1 and Gonix v1.1.0 before making changes.",
      "intro": "Automation is useful when it makes a task repeatable and reviewable, not when it hides decisions. This guide builds a small, local workflow using the published Gonix v1.1.0 interface and Windows PowerShell 5.1. It does not install software or change Windows settings.",
      "sections": [
        [
          "prepare",
          "Prepare an isolated working folder",
          "<p>Obtain the standard ZIP from the <a href=\"https://github.com/ggonn-arg/gonix/releases/tag/v1.1.0\">official release</a>, check it against the published checksum using <a href=\"../verify-download-sha256/\" data-track-doc>the download verification guide</a>, and extract it to a dedicated folder. Review the scripts and keep the original archive. Use a test machine or a VM snapshot if you later intend to apply changes.</p><p>Open Windows PowerShell from the extracted folder. The script declares version 5.1 as its minimum; the commands below are written for that version. Check the current shell and its execution policy before proceeding:</p><pre><code>$PSVersionTable.PSVersion\nGet-ExecutionPolicy -List</code></pre><p>Execution policy is not proof of safety. Respect organization policies; do not disable security controls or set a machine-wide bypass to make an unfamiliar script run.</p>"
        ],
        [
          "preview",
          "Start with a preview, not an installation",
          "<p>The published <code>-DryRun -Profile</code> parameter set previews a profile without applying it. The recommended profile is a useful example because it does not force a high-performance power plan. Inspect the reported changes, applicability and exclusions; a preview is not a guarantee of later success.</p><pre><code>.\\Gonix.ps1 -DryRun -Profile recomendado</code></pre><p>The profile ID stays the same even when the interface language changes. See <a href=\"../understanding-gonix-optimization-profiles/\" data-track-doc>the six profiles</a> before selecting another one.</p>"
        ],
        [
          "record",
          "Record a diagnostic baseline",
          "<p>Gonix v1.1.0 exposes a read-only diagnostic parameter set that returns JSON. Write the result into a local file using UTF-8 and validate that PowerShell can parse it. Choose a new filename so you do not overwrite evidence from a previous run.</p><pre><code>$file = Join-Path (Get-Location) (\"before-{0}.json\" -f (Get-Date -Format yyyyMMdd-HHmmss))\n.\\Gonix.ps1 -Diagnostics | Set-Content -LiteralPath $file -Encoding UTF8\nGet-Content -LiteralPath $file -Raw | ConvertFrom-Json | Out-Null</code></pre><p>Stop if the command reports an error or produces invalid JSON. A readable report is not a benchmark. It may contain device and configuration details; review it locally before sharing.</p>"
        ],
        [
          "compare",
          "Compare after an authorized change",
          "<p>If you later make one reviewed change, repeat the diagnostic under comparable conditions and supply the original report as the baseline:</p><pre><code>.\\Gonix.ps1 -Diagnostics -Baseline $file</code></pre><p>Save results and note the version, Windows build, time and whether you restarted. CPU and memory samples can fluctuate; use controlled repeated measurements for performance claims. Keep configuration exports and logs separate from the diagnostic report.</p>"
        ],
        [
          "limits",
          "Know when automation should stop",
          "<p>The release also supports configuration export, import previews and non-interactive imports; the latter can modify the machine and require administrator privileges. Do not schedule them or run them on other PCs without explicit authorization, a reviewed configuration and a recovery plan. The parameter sets are distinct: do not combine incompatible flags.</p><p>Start with <a href=\"../how-to-use-gonix/\" data-track-doc>the user workflow</a> and <a href=\"../how-to-reverse-gonix-settings/\" data-track-doc>the reversal guide</a> before applying any change. Avoid treating exit codes alone as proof that every individual setting succeeded; inspect the actual results.</p>"
        ]
      ]
    },
    "es": {
      "slug": "automatizacion-windows-con-powershell",
      "title": "Automatización de Windows con PowerShell: un flujo prudente con Gonix",
      "description": "Aprendé a inspeccionar, simular y documentar ajustes de Windows con PowerShell 5.1 y Gonix v1.1.0 antes de modificar el sistema.",
      "intro": "Automatizar sirve para repetir y revisar una tarea, no para ocultar decisiones. Esta guía arma un flujo local con la interfaz publicada de Gonix v1.1.0 y Windows PowerShell 5.1. No instala software ni modifica ajustes de Windows.",
      "sections": [
        [
          "prepare",
          "Prepará una carpeta aislada",
          "<p>Obtené el ZIP estándar desde el <a href=\"https://github.com/ggonn-arg/gonix/releases/tag/v1.1.0\">release oficial</a>, comprobalo contra la suma publicada con <a href=\"../verificar-descarga-sha256/\" data-track-doc>la guía de verificación</a> y extraelo en una carpeta dedicada. Revisá los scripts y conservá el archivo original. Si más adelante vas a aplicar cambios, usá un equipo de prueba o una VM con snapshot.</p><p>Abrí Windows PowerShell desde la carpeta extraída. El script declara 5.1 como versión mínima; estos comandos están escritos para esa versión. Consultá la versión de la consola y las directivas de ejecución:</p><pre><code>$PSVersionTable.PSVersion\nGet-ExecutionPolicy -List</code></pre><p>La directiva de ejecución no demuestra seguridad. Respetá las políticas de tu organización; no desactives controles ni habilites un bypass global para ejecutar scripts desconocidos.</p>"
        ],
        [
          "preview",
          "Empezá por simular, no por instalar",
          "<p>El conjunto de parámetros publicado <code>-DryRun -Profile</code> previsualiza un perfil sin aplicarlo. Recomendado es un ejemplo útil porque no fuerza un plan de alto rendimiento. Revisá los cambios, su aplicabilidad y las exclusiones informadas; la simulación no garantiza el éxito posterior.</p><pre><code>.\\Gonix.ps1 -DryRun -Profile recomendado</code></pre><p>El ID del perfil no cambia con el idioma de la interfaz. Consultá <a href=\"../entender-perfiles-de-optimizacion-gonix/\" data-track-doc>los seis perfiles</a> antes de elegir otro.</p>"
        ],
        [
          "record",
          "Registrá un diagnóstico inicial",
          "<p>Gonix v1.1.0 incluye un conjunto de parámetros de diagnóstico de solo lectura que devuelve JSON. Guardá el resultado en un archivo local UTF-8 y comprobá que PowerShell pueda interpretarlo. Elegí un nombre nuevo para no sobrescribir evidencia anterior.</p><pre><code>$file = Join-Path (Get-Location) (\"before-{0}.json\" -f (Get-Date -Format yyyyMMdd-HHmmss))\n.\\Gonix.ps1 -Diagnostics | Set-Content -LiteralPath $file -Encoding UTF8\nGet-Content -LiteralPath $file -Raw | ConvertFrom-Json | Out-Null</code></pre><p>Detenete si el comando informa un error o produce JSON inválido. Un informe legible no es un benchmark. Puede contener datos del equipo y la configuración; revisalo localmente antes de compartirlo.</p>"
        ],
        [
          "compare",
          "Compará después de un cambio autorizado",
          "<p>Si más adelante hacés un cambio revisado, repetí el diagnóstico en condiciones comparables y usá el informe inicial como referencia:</p><pre><code>.\\Gonix.ps1 -Diagnostics -Baseline $file</code></pre><p>Guardá resultados y anotá versión, compilación de Windows, hora y si reiniciaste. Las muestras de CPU y memoria fluctúan; para afirmar mejoras de rendimiento hacen falta mediciones repetidas y controladas. Separá las exportaciones de configuración y registros del informe de diagnóstico.</p>"
        ],
        [
          "limits",
          "Reconocé cuándo debe detenerse la automatización",
          "<p>El release también permite exportar configuraciones, simular importaciones e importar sin interacción; esto último puede modificar el equipo y requiere permisos de administrador. No lo programes ni ejecutes en otras PC sin autorización expresa, configuración revisada y plan de recuperación. Los conjuntos de parámetros son distintos: no combines opciones incompatibles.</p><p>Leé <a href=\"../como-usar-gonix/\" data-track-doc>el flujo de uso</a> y <a href=\"../como-revertir-ajustes-de-gonix/\" data-track-doc>la guía de reversión</a> antes de aplicar cambios. No tomes solamente el código de salida como prueba de que cada ajuste se aplicó correctamente; inspeccioná los resultados.</p>"
        ]
      ]
    }
  },
  {
    "reviewed": "2026-12-12",
    "references": {
      "en": [
        [
          "https://github.com/ggonn-arg/gonix/releases/tag/v1.1.0",
          "GitHub · v1.1.0 release and SBOM files"
        ],
        [
          "https://github.com/ggonn-arg/gonix/blob/f63f448dc9fd39d3dceff5a7bc6b957caefa1078/Gonix.ps1",
          "Gonix · Published entry point"
        ],
        [
          "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.security/get-authenticodesignature",
          "Microsoft Learn · Get-AuthenticodeSignature"
        ],
        [
          "https://docs.github.com/en/actions/how-tos/secure-your-work/use-artifact-attestations/use-artifact-attestations",
          "GitHub Docs · Artifact attestations"
        ]
      ],
      "es": [
        [
          "https://github.com/ggonn-arg/gonix/releases/tag/v1.1.0",
          "GitHub · Release v1.1.0 y archivos SBOM"
        ],
        [
          "https://github.com/ggonn-arg/gonix/blob/f63f448dc9fd39d3dceff5a7bc6b957caefa1078/Gonix.ps1",
          "Gonix · Punto de entrada publicado"
        ],
        [
          "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.security/get-authenticodesignature",
          "Microsoft Learn · Get-AuthenticodeSignature"
        ],
        [
          "https://docs.github.com/en/actions/how-tos/secure-your-work/use-artifact-attestations/use-artifact-attestations",
          "GitHub Docs · Certificaciones de artefactos"
        ]
      ]
    },
    "en": {
      "slug": "open-source-software-security",
      "title": "Open-source software security: how to evaluate a Windows utility",
      "description": "Evaluate a Windows utility using source review, release checksums, signatures, SBOMs and cautious execution without treating any single signal as proof of safety.",
      "intro": "Open source allows inspection and independent review, but it does not automatically make software trustworthy. Evaluate the exact release you are about to run, especially if it can make administrative changes to Windows.",
      "sections": [
        [
          "source",
          "Check the source and the release identity",
          "<p>Start with the official repository, identify its owner, and compare the tag and release notes with the version you downloaded. Gonix v1.1.0 points to <code>f63f448dc9fd39d3dceff5a7bc6b957caefa1078</code>. Its MIT license describes reuse permissions, not an assurance of security.</p><p>Inspect the entry point, modules that write system settings, dependency declarations and build workflow. Review what privileges are needed, whether network access occurs, what gets stored locally and how failures are handled. A tagged source tree alone does not establish that a downloaded ZIP was built from it.</p>"
        ],
        [
          "integrity",
          "Verify the exact artifact",
          "<p>The <a href=\"https://github.com/ggonn-arg/gonix/releases/tag/v1.1.0\">official release</a> provides separate standard and WinGet ZIPs. Check the SHA-256 of the specific file you chose and compare it to the corresponding trusted value using <a href=\"../verify-download-sha256/\" data-track-doc>the verification procedure</a>. Different packages can have different valid hashes.</p><p>A checksum helps identify byte changes. It is not an independent signature: if an attacker can replace both a file and its checksum at the source, matching values do not detect that compromise. Never substitute a checksum of a different release or of the checksum file itself.</p>"
        ],
        [
          "signatures",
          "Distinguish signatures, provenance and inventories",
          "<p>Authenticode can report whether a Windows file carries a signature and the status of that signature. After validating the archive and extracting without running anything, inspect a script if applicable:</p><pre><code>Get-AuthenticodeSignature -FilePath .\\Gonix.ps1 | Select-Object Status, StatusMessage, SignerCertificate</code></pre><p>Check the expected publisher and trust chain; an unsigned file or an invalid signature must not be treated as verified. A valid signature does not guarantee safe behavior. GitHub artifact attestations can provide verifiable build provenance when the publisher actually generates them. Do not assume they exist merely because a release is hosted on GitHub.</p><p>Gonix v1.1.0 lists CycloneDX SBOM files for both ZIPs. An SBOM helps identify components for review, but is not a vulnerability-free certificate or proof that the inventory is complete.</p>"
        ],
        [
          "scans",
          "Use malware scans as one signal",
          "<p>Scan the exact archive with your existing security software before running it. If using a public multi-engine service, start by searching the verified SHA-256. Reports for a different hash do not describe your file. The earlier historical Gonix report is not evidence for either current v1.1.0 ZIP.</p><p>A zero-detection result only describes a particular scan at a particular time. False positives and missed threats exist. Do not disable Defender or upload private logs, credentials, configurations or backups to a public scanner.</p>"
        ],
        [
          "execution",
          "Make the first run reversible",
          "<p>Review the actual commands, use a VM snapshot or a backed-up test machine, and begin with a diagnostic or preview rather than an administrative modification. Restrict permissions and avoid automated remote script execution. Read <a href=\"../windows-automation-with-powershell/\" data-track-doc>the automation guide</a> for the preview workflow.</p><p>For suspected vulnerabilities, use the repository’s <a href=\"https://github.com/ggonn-arg/gonix/security\">security reporting area</a> and published security instructions rather than exposing sensitive evidence in a public issue. Record the affected version, hash and reproducible observations. Do not disclose private information or make unsupported claims about safety.</p>"
        ]
      ]
    },
    "es": {
      "slug": "seguridad-software-codigo-abierto",
      "title": "Seguridad del software de código abierto: cómo evaluar una utilidad de Windows",
      "description": "Evaluá una utilidad de Windows mediante revisión del código, sumas del release, firmas, SBOM y ejecución prudente sin tomar ninguna señal como garantía de seguridad.",
      "intro": "El código abierto facilita la inspección y la revisión independiente, pero no vuelve confiable automáticamente a un programa. Evaluá el release exacto que vas a ejecutar, especialmente si puede modificar Windows con permisos administrativos.",
      "sections": [
        [
          "source",
          "Comprobá el código y la identidad del release",
          "<p>Partí del repositorio oficial, identificá al responsable y compará el tag y las notas del release con la versión descargada. Gonix v1.1.0 apunta a <code>f63f448dc9fd39d3dceff5a7bc6b957caefa1078</code>. Su licencia MIT describe permisos de reutilización, no una garantía de seguridad.</p><p>Inspeccioná el punto de entrada, los módulos que escriben ajustes del sistema, las dependencias y el proceso de compilación. Revisá los permisos necesarios, el acceso a la red, los datos guardados localmente y el manejo de errores. Un árbol de código etiquetado no demuestra por sí solo que un ZIP se haya generado desde él.</p>"
        ],
        [
          "integrity",
          "Verificá el artefacto exacto",
          "<p>El <a href=\"https://github.com/ggonn-arg/gonix/releases/tag/v1.1.0\">release oficial</a> ofrece ZIP estándar y ZIP WinGet separados. Calculá SHA-256 del archivo elegido y comparalo con su valor confiable mediante <a href=\"../verificar-descarga-sha256/\" data-track-doc>el procedimiento de verificación</a>. Distintos paquetes pueden tener hashes válidos diferentes.</p><p>Una suma permite identificar cambios de bytes. No es una firma independiente: si alguien puede reemplazar el archivo y su suma en el origen, la coincidencia no detecta esa alteración. No sustituyas la suma por la de otra versión ni por la del propio archivo de comprobación.</p>"
        ],
        [
          "signatures",
          "Distinguí firmas, procedencia e inventarios",
          "<p>Authenticode puede informar si un archivo Windows contiene una firma y cuál es su estado. Después de verificar el ZIP y extraerlo sin ejecutar nada, inspeccioná el script si corresponde:</p><pre><code>Get-AuthenticodeSignature -FilePath .\\Gonix.ps1 | Select-Object Status, StatusMessage, SignerCertificate</code></pre><p>Comprobá el publicador esperado y la cadena de confianza; un archivo sin firma o con firma inválida no debe considerarse verificado. Una firma válida no garantiza comportamiento seguro. Las certificaciones de artefactos de GitHub pueden aportar procedencia verificable si el publicador las genera. No supongas que existen solamente porque el release está en GitHub.</p><p>Gonix v1.1.0 lista archivos SBOM CycloneDX para ambos ZIP. Un SBOM ayuda a identificar componentes, pero no certifica ausencia de vulnerabilidades ni demuestra que el inventario esté completo.</p>"
        ],
        [
          "scans",
          "Usá análisis antimalware como una señal más",
          "<p>Analizá el archivo exacto con tu software de seguridad antes de ejecutarlo. Si usás un servicio público con varios motores, empezá buscando el SHA-256 verificado. Los informes de otro hash no describen tu archivo. El informe histórico anterior de Gonix no constituye evidencia para ninguno de los dos ZIP actuales de v1.1.0.</p><p>Cero detecciones describe solamente un análisis concreto en un momento determinado. Existen falsos positivos y amenazas no detectadas. No desactives Defender ni subas registros privados, credenciales, configuraciones o respaldos a un analizador público.</p>"
        ],
        [
          "execution",
          "Hacé que la primera ejecución sea reversible",
          "<p>Revisá los comandos reales, usá una VM con snapshot o un equipo de prueba respaldado, y comenzá por diagnosticar o simular en vez de modificar con permisos administrativos. Limitá los permisos y evitá ejecutar scripts remotos automáticamente. Consultá <a href=\"../automatizacion-windows-con-powershell/\" data-track-doc>la guía de automatización</a>.</p><p>Ante una posible vulnerabilidad, usá <a href=\"https://github.com/ggonn-arg/gonix/security\">el área de seguridad del repositorio</a> y sus instrucciones publicadas en vez de exponer evidencia sensible en una incidencia pública. Registrá versión, hash y observaciones reproducibles. No publiques información privada ni afirmaciones de seguridad sin sustento.</p>"
        ]
      ]
    }
  },
  {
    "reviewed": "2026-12-12",
    "references": {
      "en": [
        [
          "https://github.com/ggonn-arg/gonix/blob/f63f448dc9fd39d3dceff5a7bc6b957caefa1078/lib/Mantenimiento.ps1",
          "Gonix · Maintenance implementation in v1.1.0"
        ],
        [
          "https://support.microsoft.com/en-us/windows/experience/backup-recovery/use-the-system-file-checker-tool-to-repair-missing-or-corrupted-system-files",
          "Microsoft Support · Repair missing or corrupted system files"
        ],
        [
          "https://support.microsoft.com/en-us/windows/experience/backup-recovery/recovery-options-in-windows",
          "Microsoft Support · Windows recovery options"
        ],
        [
          "https://support.microsoft.com/en-us/windows/deployment/updates-lifecycle/troubleshoot-problems-updating-windows",
          "Microsoft Support · Windows Update troubleshooting"
        ]
      ],
      "es": [
        [
          "https://github.com/ggonn-arg/gonix/blob/f63f448dc9fd39d3dceff5a7bc6b957caefa1078/lib/Mantenimiento.ps1",
          "Gonix · Implementación de mantenimiento en v1.1.0"
        ],
        [
          "https://support.microsoft.com/en-us/windows/experience/backup-recovery/use-the-system-file-checker-tool-to-repair-missing-or-corrupted-system-files",
          "Microsoft Support · Reparar archivos del sistema dañados"
        ],
        [
          "https://support.microsoft.com/en-us/windows/experience/backup-recovery/recovery-options-in-windows",
          "Microsoft Support · Opciones de recuperación de Windows"
        ],
        [
          "https://support.microsoft.com/en-us/windows/deployment/updates-lifecycle/troubleshoot-problems-updating-windows",
          "Microsoft Support · Solucionar problemas de Windows Update"
        ]
      ]
    },
    "en": {
      "slug": "windows-maintenance-and-recovery",
      "title": "Windows maintenance and recovery: choose the right repair",
      "description": "Learn when to use Windows repair tools, what Gonix v1.1.0 maintenance options actually do and how to recover without unnecessary changes.",
      "intro": "Maintenance should address an observed problem. Freeing disk space, repairing system files and restoring an earlier configuration are different tasks. Start with the symptom, preserve your data and choose the least disruptive repair.",
      "sections": [
        [
          "triage",
          "Start with a symptom and a backup",
          "<p>Write down when the problem began, recent updates or settings changes, free disk space and any error code. Save important files to a separate location; verify that you can access the backup. Keep recovery credentials available privately if device encryption is enabled.</p><p>If a Gonix setting caused the issue, start with its recorded history and <a href=\"../how-to-reverse-gonix-settings/\" data-track-doc>the reversal guide</a>. If the computer does not start, use Windows recovery options rather than trying to run Gonix blindly. A restore point is not a personal file backup.</p>"
        ],
        [
          "cleanup",
          "Use cleanup only when storage is the problem",
          "<p>In Gonix v1.1.0, main menu option 7 opens maintenance. Its option 1 targets user and Windows temporary files and also attempts to empty the Recycle Bin. It skips files in use and asks for confirmation. This cleanup is not reversible.</p><p>Check the Recycle Bin and save work before considering it. Do not assume freeing disk space will improve frame rates. Windows Settings storage tools offer an alternative for reviewing what to remove. Do not manually delete unfamiliar system directories.</p>"
        ],
        [
          "repair-files",
          "Repair Windows components when corruption is suspected",
          "<p>Gonix maintenance option 2 invokes SFC and option 3 invokes DISM image repair. Microsoft recommends DISM before SFC when repairing suspected system file corruption. If appropriate, after backing up, use an elevated terminal and run the commands in that order, allowing each to finish:</p><pre><code>DISM.exe /Online /Cleanup-Image /RestoreHealth\nsfc.exe /scannow</code></pre><p>These are repair operations, not read-only diagnostics or routine speed tweaks. DISM may need Windows Update or another suitable repair source. Record any error and use Microsoft’s guidance rather than repeatedly running commands that fail. Do not interrupt servicing deliberately.</p>"
        ],
        [
          "network-update",
          "Treat network and update repairs separately",
          "<p>For an isolated connection problem, check the router, adapter and whether other devices are affected first. Gonix maintenance option 4 flushes DNS and renews IP; option 5 is a more disruptive Winsock/TCP-IP reset requiring confirmation. Network repairs can temporarily interrupt connections and affect custom settings.</p><p>For Windows Update failures, record the error, follow Microsoft’s troubleshooting instructions and try the built-in troubleshooter before considering Gonix option 6. The published implementation journals service states during the component reset and attempts recovery, but success is not guaranteed. Avoid this on managed or remote-only systems without the administrator’s approval.</p>"
        ],
        [
          "recover",
          "Escalate recovery only as needed",
          "<p>Option 7 of the maintenance submenu manages optional Windows features; it is not a universal repair. Changes can require a restart and may affect virtualization or other dependencies. Review the exact feature before enabling or disabling it.</p><p>If a specific recorded setting cannot be reversed or Windows remains unstable, consider System Restore, Windows Recovery Environment or repair installation as appropriate. Reset and reinstallation can remove applications or files depending on the chosen option; follow official instructions and back up first. After recovery, confirm the original symptom is gone before applying more changes.</p><p>For repeatable documentation, see <a href=\"../windows-automation-with-powershell/\" data-track-doc>the automation guide</a> and <a href=\"../windows-11-optimization-guide/\" data-track-doc>the optimization guide</a>.</p>"
        ]
      ]
    },
    "es": {
      "slug": "mantenimiento-y-recuperacion-de-windows",
      "title": "Mantenimiento y recuperación de Windows: elegí la reparación adecuada",
      "description": "Conocé cuándo usar las herramientas de reparación de Windows, qué hacen las opciones reales de mantenimiento de Gonix v1.1.0 y cómo recuperar el sistema.",
      "intro": "El mantenimiento debe responder a un problema observado. Liberar almacenamiento, reparar archivos de sistema y restaurar una configuración anterior son tareas diferentes. Partí del síntoma, protegé tus datos y elegí la reparación menos invasiva.",
      "sections": [
        [
          "triage",
          "Empezá por el síntoma y un respaldo",
          "<p>Anotá cuándo comenzó el problema, actualizaciones o cambios recientes, espacio libre y cualquier código de error. Guardá los archivos importantes en una ubicación separada y verificá que puedas acceder al respaldo. Si hay cifrado del dispositivo, conservá las credenciales de recuperación de forma privada.</p><p>Si el problema apareció por un ajuste de Gonix, comenzá por el historial registrado y <a href=\"../como-revertir-ajustes-de-gonix/\" data-track-doc>la guía de reversión</a>. Si el equipo no arranca, usá las opciones de recuperación de Windows en vez de intentar ejecutar Gonix a ciegas. Un punto de restauración no es un respaldo de archivos personales.</p>"
        ],
        [
          "cleanup",
          "Limpiá solamente cuando el problema sea el almacenamiento",
          "<p>En Gonix v1.1.0, la opción 7 del menú principal abre mantenimiento. La opción 1 de ese submenú apunta a archivos temporales del usuario y Windows y también intenta vaciar la papelera. Omite archivos en uso y solicita confirmación. Esta limpieza no se puede deshacer.</p><p>Revisá la papelera y guardá el trabajo antes de considerarla. No supongas que liberar disco aumenta los FPS. Las herramientas de almacenamiento de Configuración de Windows son una alternativa para revisar qué eliminar. No borres manualmente directorios de sistema desconocidos.</p>"
        ],
        [
          "repair-files",
          "Repará componentes de Windows ante sospecha de corrupción",
          "<p>La opción 2 de mantenimiento ejecuta SFC y la opción 3, la reparación de imagen DISM. Microsoft recomienda DISM antes de SFC al reparar posibles daños en archivos de sistema. Si corresponde, después de respaldar, usá una terminal elevada y ejecutá los comandos en ese orden, dejando que termine cada uno:</p><pre><code>DISM.exe /Online /Cleanup-Image /RestoreHealth\nsfc.exe /scannow</code></pre><p>Son operaciones de reparación, no diagnósticos de solo lectura ni ajustes rutinarios de velocidad. DISM puede necesitar Windows Update u otro origen de reparación adecuado. Registrá los errores y consultá la guía de Microsoft en lugar de repetir indefinidamente comandos fallidos. No interrumpas deliberadamente el mantenimiento.</p>"
        ],
        [
          "network-update",
          "Separá la reparación de red de la de actualizaciones",
          "<p>Ante un problema aislado de conexión, revisá primero el router, el adaptador y si afecta a otros equipos. La opción 4 de mantenimiento limpia DNS y renueva IP; la opción 5 reinicia Winsock/TCP-IP de forma más invasiva y solicita confirmación. Las reparaciones de red pueden interrumpir temporalmente las conexiones y afectar configuraciones personalizadas.</p><p>Ante fallos de Windows Update, anotá el error, seguí las instrucciones de Microsoft y probá el solucionador integrado antes de considerar la opción 6 de Gonix. La implementación publicada registra los estados de servicios durante el reinicio de componentes e intenta recuperarlos, pero no garantiza el éxito. Evitalo en sistemas administrados o accesibles únicamente de forma remota sin aprobación del administrador.</p>"
        ],
        [
          "recover",
          "Escalá la recuperación solamente si es necesario",
          "<p>La opción 7 del submenú de mantenimiento administra funciones opcionales de Windows; no es una reparación universal. Los cambios pueden requerir reinicio y afectar virtualización u otras dependencias. Revisá la función exacta antes de habilitarla o deshabilitarla.</p><p>Si un ajuste registrado no se puede revertir o Windows sigue inestable, considerá Restaurar sistema, el entorno de recuperación o una instalación de reparación según el caso. Restablecer o reinstalar puede eliminar aplicaciones o archivos según la opción elegida; seguí las instrucciones oficiales y respaldá primero. Después de recuperar el equipo, confirmá que desapareció el síntoma original antes de aplicar más cambios.</p><p>Para documentar de forma repetible, consultá <a href=\"../automatizacion-windows-con-powershell/\" data-track-doc>la guía de automatización</a> y <a href=\"../guia-de-optimizacion-windows-11/\" data-track-doc>la guía de optimización</a>.</p>"
        ]
      ]
    }
  }
]);

articles.push(...[
  {
    "reviewed": "2026-12-12",
    "references": {
      "en": [
        [
          "https://github.com/ggonn-arg/gonix/blob/f63f448dc9fd39d3dceff5a7bc6b957caefa1078/Gonix.ps1",
          "Gonix v1.1.0 · Entry point"
        ],
        [
          "https://github.com/ggonn-arg/gonix/blob/f63f448dc9fd39d3dceff5a7bc6b957caefa1078/lib/Core.ps1",
          "Gonix v1.1.0 · Core engine"
        ],
        [
          "https://github.com/ggonn-arg/gonix/blob/f63f448dc9fd39d3dceff5a7bc6b957caefa1078/lib/Backup.ps1",
          "Gonix v1.1.0 · History and recovery"
        ],
        [
          "https://github.com/ggonn-arg/gonix/blob/f63f448dc9fd39d3dceff5a7bc6b957caefa1078/lib/Helpers.ps1",
          "Gonix v1.1.0 · Helpers and localization"
        ],
        [
          "https://github.com/ggonn-arg/gonix/blob/f63f448dc9fd39d3dceff5a7bc6b957caefa1078/lib/UI.ps1",
          "Gonix v1.1.0 · Console interface"
        ],
        [
          "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_execution_policies?view=powershell-5.1",
          "Microsoft Learn · Execution policies"
        ]
      ],
      "es": [
        [
          "https://github.com/ggonn-arg/gonix/blob/f63f448dc9fd39d3dceff5a7bc6b957caefa1078/Gonix.ps1",
          "Gonix v1.1.0 · Punto de entrada"
        ],
        [
          "https://github.com/ggonn-arg/gonix/blob/f63f448dc9fd39d3dceff5a7bc6b957caefa1078/lib/Core.ps1",
          "Gonix v1.1.0 · Motor"
        ],
        [
          "https://github.com/ggonn-arg/gonix/blob/f63f448dc9fd39d3dceff5a7bc6b957caefa1078/lib/Backup.ps1",
          "Gonix v1.1.0 · Historial y recuperación"
        ],
        [
          "https://github.com/ggonn-arg/gonix/blob/f63f448dc9fd39d3dceff5a7bc6b957caefa1078/lib/Helpers.ps1",
          "Gonix v1.1.0 · Ayudas e idiomas"
        ],
        [
          "https://github.com/ggonn-arg/gonix/blob/f63f448dc9fd39d3dceff5a7bc6b957caefa1078/lib/UI.ps1",
          "Gonix v1.1.0 · Interfaz de consola"
        ],
        [
          "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_execution_policies?view=powershell-5.1",
          "Microsoft Learn · Políticas de ejecución"
        ]
      ]
    },
    "en": {
      "slug": "gonix-software-architecture",
      "title": "Gonix software architecture: from catalog to Windows settings",
      "description": "Explore the PowerShell entry point, JSON catalogs, risk checks, local history and recovery mechanisms in Gonix v1.1.0.",
      "intro": "Gonix separates the settings it describes from the code that applies them. Understanding those layers helps you review a change before running it, investigate an unexpected result and contribute without confusing the stable release with future development.",
      "sections": [
        [
          "entry-point",
          "The entry point and the execution modes",
          "<p>In v1.1.0, <code>Gonix.ps1</code> requires PowerShell 5.1 or later and loads the helper, backup, core, maintenance and UI scripts from the program directory. The normal interactive menu and configuration import use the administrative path. Profile preview, import preview and diagnostics have a separate read-only path.</p><p>From a verified and extracted copy, a profile preview can be requested with:</p><pre><code>.\\Gonix.ps1 -DryRun -Profile recomendado</code></pre><p>This describes intended changes, not a benchmark or proof that every operation will succeed. See <a href=\"../windows-automation-with-powershell/\" data-track-doc>the PowerShell automation guide</a> for the configuration workflow.</p>"
        ],
        [
          "catalog",
          "The data layer: catalogs, profiles and locales",
          "<p>The JSON files under <code>tweaks/</code> describe individual settings and application identifiers. The six JSON files under <code>profiles/</code> refer to setting IDs, rather than embedding an independent optimization script for each profile. <code>locales/</code> supplies localized text. <code>lib/Core.ps1</code> loads the catalogs and creates an index of settings by ID.</p><p>When reviewing a profile, follow each ID back to the individual definition. Its name is not a guarantee of a particular effect. Check the actual registry or other operation, risk level and applicability. The website catalog is documentation generated from a fixed release; browsing it does not change Windows.</p>"
        ],
        [
          "execution",
          "The engine checks applicability before writing",
          "<p>The core resolves setting definitions into concrete operations and checks the current state. It has restrictions for particular power changes on laptops and certain Ryzen 9 X3D processors. Specialized scripts handle power, services, network, startup and diagnostics. The UI presents information and requests input; the execution layer performs the change.</p><p>A setting already present, an unsupported device, a blocked policy and a failed operation are distinct outcomes. Do not interpret a profile selection as proof that every setting was applied. Check the reported results and any restart requirement before assessing behavior.</p>"
        ],
        [
          "history",
          "Local history and recovery are separate from a full backup",
          "<p><code>lib/Backup.ps1</code> manages recorded changes in <code>%ProgramData%\\Gonix\\historial.json</code> and maintains recovery records for several classes of operation. The release contains protected JSON writes, locking and routines for recovering interrupted changes. Undo validates recorded entries against the catalog; it is not a universal snapshot of Windows.</p><p>Do not edit or delete recovery records to force a clean status. A configuration export records settings rather than all personal data or the complete previous state. Use <a href=\"../how-to-reverse-gonix-settings/\" data-track-doc>the reversal guide</a> and keep a separate data backup.</p>"
        ],
        [
          "review",
          "How to review or contribute to the code",
          "<p>Start with the pinned source revision in the references. Read the entry point, the relevant JSON definition and the handler together. For a proposed change, document which Windows state is read or written, prerequisites, failure behavior, whether it can be undone and how it is tested.</p><p>Use an isolated VM or another recoverable test environment for real system changes. A passing parser check or mocked test does not establish compatibility on every Windows edition. See <a href=\"../open-source-software-security/\" data-track-doc>the open-source security guide</a> for download verification and code review. The stable product described here is the PowerShell CLI; this article does not document an unreleased graphical interface.</p>"
        ]
      ]
    },
    "es": {
      "slug": "arquitectura-del-software-gonix",
      "title": "Arquitectura interna de Gonix: del catálogo a los ajustes de Windows",
      "description": "Conocé el punto de entrada PowerShell, los catálogos JSON, las restricciones, el historial local y la recuperación de Gonix v1.1.0.",
      "intro": "Gonix separa la descripción de los ajustes del código que los aplica. Comprender esas capas permite revisar un cambio antes de ejecutarlo, investigar un resultado inesperado y contribuir sin confundir el release estable con el desarrollo futuro.",
      "sections": [
        [
          "entry-point",
          "El punto de entrada y los modos de ejecución",
          "<p>En v1.1.0, <code>Gonix.ps1</code> requiere PowerShell 5.1 o posterior y carga los scripts de ayuda, respaldo, núcleo, mantenimiento e interfaz desde la carpeta del programa. El menú interactivo normal y la importación de configuración usan la ruta administrativa. La simulación de perfiles, la simulación de importación y los diagnósticos tienen una ruta separada de solo lectura.</p><p>Desde una copia verificada y extraída, podés solicitar una simulación de perfil:</p><pre><code>.\\Gonix.ps1 -DryRun -Profile recomendado</code></pre><p>Esto describe los cambios previstos, no constituye una medición de rendimiento ni demuestra que cada operación tendrá éxito. Consultá <a href=\"../automatizacion-windows-con-powershell/\" data-track-doc>la guía de automatización con PowerShell</a> para el flujo de configuración.</p>"
        ],
        [
          "catalog",
          "La capa de datos: catálogos, perfiles e idiomas",
          "<p>Los JSON de <code>tweaks/</code> describen ajustes individuales e identificadores de aplicaciones. Los seis JSON de <code>profiles/</code> hacen referencia a los IDs de ajustes, en lugar de incluir un script de optimización independiente por perfil. <code>locales/</code> aporta textos localizados. <code>lib/Core.ps1</code> carga los catálogos y crea un índice de ajustes por ID.</p><p>Al revisar un perfil, seguí cada ID hasta su definición individual. Su nombre no garantiza un efecto determinado. Comprobá la operación de registro u otro tipo, su nivel de riesgo y su aplicabilidad. El catálogo web es documentación generada desde un release fijo; consultarlo no modifica Windows.</p>"
        ],
        [
          "execution",
          "El motor comprueba la aplicabilidad antes de escribir",
          "<p>El núcleo resuelve las definiciones en operaciones concretas y comprueba el estado actual. Tiene restricciones para determinados cambios de energía en notebooks y ciertos procesadores Ryzen 9 X3D. Los scripts especializados administran energía, servicios, red, inicio y diagnósticos. La interfaz presenta información y solicita datos; la capa de ejecución realiza el cambio.</p><p>Un ajuste ya presente, un dispositivo incompatible, una política bloqueada y una operación fallida son resultados distintos. No interpretes la selección de un perfil como prueba de que se aplicó todo. Revisá el resultado informado y cualquier requisito de reinicio antes de evaluar el comportamiento.</p>"
        ],
        [
          "history",
          "El historial y la recuperación local no sustituyen un respaldo completo",
          "<p><code>lib/Backup.ps1</code> administra los cambios registrados en <code>%ProgramData%\\Gonix\\historial.json</code> y mantiene registros de recuperación para varias clases de operación. El release contiene escritura protegida de JSON, bloqueo y rutinas de recuperación ante cambios interrumpidos. La reversión valida las entradas registradas contra el catálogo; no es una captura universal de Windows.</p><p>No edites ni borres los registros de recuperación para forzar un estado limpio. Una exportación de configuración registra ajustes, no todos los datos personales ni el estado previo completo. Usá <a href=\"../como-revertir-ajustes-de-gonix/\" data-track-doc>la guía de reversión</a> y conservá un respaldo de datos independiente.</p>"
        ],
        [
          "review",
          "Cómo revisar el código o contribuir",
          "<p>Comenzá por la revisión fija del código en las referencias. Leé en conjunto el punto de entrada, la definición JSON pertinente y el controlador. Para un cambio propuesto, documentá qué estado de Windows lee o escribe, los requisitos, el comportamiento ante fallos, si se puede deshacer y cómo se prueba.</p><p>Usá una máquina virtual aislada u otro entorno recuperable para cambios reales del sistema. Una comprobación de sintaxis o una prueba simulada aprobada no demuestra compatibilidad con todas las ediciones de Windows. Consultá <a href=\"../seguridad-software-codigo-abierto/\" data-track-doc>la guía de seguridad de código abierto</a> para verificar descargas y revisar código. El producto estable aquí descrito es la CLI PowerShell; este artículo no documenta una interfaz gráfica sin publicar.</p>"
        ]
      ]
    }
  },
  {
    "reviewed": "2026-12-12",
    "references": {
      "en": [
        [
          "https://github.com/ggonn-arg/gonix/blob/f63f448dc9fd39d3dceff5a7bc6b957caefa1078/tweaks/avanzado.json",
          "Gonix v1.1.0 · Advanced settings"
        ],
        [
          "https://github.com/ggonn-arg/gonix/blob/f63f448dc9fd39d3dceff5a7bc6b957caefa1078/tweaks/privacidad.json",
          "Gonix v1.1.0 · Privacy settings"
        ],
        [
          "https://github.com/ggonn-arg/gonix/blob/f63f448dc9fd39d3dceff5a7bc6b957caefa1078/BENCHMARKS.md",
          "Gonix v1.1.0 · Measurement protocol"
        ],
        [
          "https://learn.microsoft.com/en-us/windows-hardware/customize/power-settings/options-for-core-parking-cpmincores",
          "Microsoft Learn · Core Parking"
        ],
        [
          "https://learn.microsoft.com/en-us/windows-hardware/drivers/usbcon/usb-selective-suspend",
          "Microsoft Learn · USB selective suspend"
        ],
        [
          "https://support.microsoft.com/en-us/windows/experience/backup-recovery/recovery-options-in-windows",
          "Microsoft Support · Recovery options"
        ]
      ],
      "es": [
        [
          "https://github.com/ggonn-arg/gonix/blob/f63f448dc9fd39d3dceff5a7bc6b957caefa1078/tweaks/avanzado.json",
          "Gonix v1.1.0 · Ajustes avanzados"
        ],
        [
          "https://github.com/ggonn-arg/gonix/blob/f63f448dc9fd39d3dceff5a7bc6b957caefa1078/tweaks/privacidad.json",
          "Gonix v1.1.0 · Ajustes de privacidad"
        ],
        [
          "https://github.com/ggonn-arg/gonix/blob/f63f448dc9fd39d3dceff5a7bc6b957caefa1078/BENCHMARKS.md",
          "Gonix v1.1.0 · Protocolo de medición"
        ],
        [
          "https://learn.microsoft.com/en-us/windows-hardware/customize/power-settings/options-for-core-parking-cpmincores",
          "Microsoft Learn · Core Parking"
        ],
        [
          "https://learn.microsoft.com/en-us/windows-hardware/drivers/usbcon/usb-selective-suspend",
          "Microsoft Learn · Suspensión selectiva USB"
        ],
        [
          "https://support.microsoft.com/en-us/windows/experience/backup-recovery/recovery-options-in-windows",
          "Microsoft Support · Opciones de recuperación"
        ]
      ]
    },
    "en": {
      "slug": "risks-of-aggressive-windows-optimization",
      "title": "Risks of aggressive Windows optimization: when less is safer",
      "description": "Identify risky Windows tweaks, recognize hardware and security trade-offs, and choose a measured, reversible approach with Gonix v1.1.0.",
      "intro": "An optimization is only useful if the computer still performs its real job. A shorter process list, higher power draw or a different registry value is not evidence of better responsiveness. This guide helps decide when not to apply a tweak.",
      "sections": [
        [
          "risk-budget",
          "Set a risk budget before changing anything",
          "<p>Start with a concrete symptom and record its baseline. A work computer may value printing, notifications and predictable updates more than a smaller background process count. A laptop needs battery life and thermal headroom. A gaming PC needs consistent frame times, not merely a higher instantaneous FPS value.</p><p>Prefer Windows Settings or a single low-impact adjustment when it addresses the symptom. On a managed computer, ask its administrator; do not override organization policies. Gonix risk labels help you compare settings, but even a low-risk change can remove something you rely on.</p>"
        ],
        [
          "power",
          "Power, latency and hardware trade-offs",
          "<p>Gonix v1.1.0 places maximum-performance power plans, disabling Core Parking, foreground CPU scheduling changes and disabling fullscreen optimizations in its high-risk catalog. Core Parking changes can raise idle power and temperature; the release restricts certain power changes on notebooks and specific Ryzen 9 X3D systems. These checks do not guarantee a safe result on every PC.</p><p>HAGS can improve or worsen a particular workload. Nagle changes are experimental TCP adjustments, not a universal fix for game latency. Microsoft recommends retaining USB selective suspend under normal conditions. Prefer the default power behavior unless a specific, repeatable problem justifies testing a change. See <a href=\"../windows-gaming-optimization-myths-and-reality/\" data-track-doc>the gaming guide</a> for a measurement method.</p>"
        ],
        [
          "security",
          "Do not trade essential protection for a speed claim",
          "<p>Keep security updates, firewall and real-time protection enabled. Do not disable Defender or other security layers simply because a script or video claims more FPS. The Gonix privacy catalog includes a setting to stop automatic Defender sample submission; that is not a switch for disabling real-time protection, but it may reduce information available for cloud-assisted analysis.</p><p>Review the impact of disabling location, background apps or feedback before applying a broad privacy profile. Some notifications and location-dependent functions may stop working. Reduced diagnostic data is not anonymity. See <a href=\"../windows-privacy-and-telemetry/\" data-track-doc>the privacy guide</a> for distinctions and limits.</p>"
        ],
        [
          "irreversible",
          "Know which operations history cannot undo",
          "<p>Removing applications is different from changing a registry setting. Reinstalling a package does not necessarily restore its previous data, provisioning or dependencies. Gonix temporary-file cleanup also attempts to empty the Recycle Bin and is not reversible.</p><p>Keep a tested file backup before deleting anything. Create a restore point when available, but do not treat it as a personal-file backup. Network and Windows Update repair operations can interrupt connectivity or servicing; use them only for a diagnosed problem. The <a href=\"../windows-maintenance-and-recovery/\" data-track-doc>maintenance guide</a> explains how to escalate recovery.</p>"
        ],
        [
          "stop",
          "A practical stop rule for optimization",
          "<p>Before applying a change, write down the expected outcome, how you will measure it and how you will undo it. Apply one change, restart if required, repeat the same workload and check side effects. Stop when the symptom is resolved or the result is indistinguishable from normal measurement variation.</p><p>If a feature breaks, undo the most recent recorded change and check it before trying another. If a change cannot be reversed or Windows is unstable, use the appropriate recovery method. Do not stack more tweaks to compensate for an unexplained failure. Review <a href=\"../how-to-reverse-gonix-settings/\" data-track-doc>reversal instructions</a> and <a href=\"../understanding-gonix-optimization-profiles/\" data-track-doc>profile contents</a> before choosing a batch of settings.</p>"
        ]
      ]
    },
    "es": {
      "slug": "riesgos-de-la-optimizacion-agresiva-de-windows",
      "title": "Riesgos de la optimización agresiva de Windows: cuándo menos es más seguro",
      "description": "Identificá ajustes riesgosos, sus efectos sobre hardware y seguridad, y elegí una optimización medible y reversible con Gonix v1.1.0.",
      "intro": "Optimizar solo sirve si la computadora sigue cumpliendo su función real. Una lista más corta de procesos, un consumo mayor o un valor distinto en el registro no demuestran mejor respuesta. Esta guía ayuda a decidir cuándo conviene no aplicar un ajuste.",
      "sections": [
        [
          "risk-budget",
          "Definí cuánto riesgo podés aceptar antes de cambiar algo",
          "<p>Empezá por un síntoma concreto y registrá una línea base. En un equipo de trabajo, imprimir, recibir notificaciones y actualizar de forma previsible puede importar más que reducir procesos de fondo. Una notebook necesita autonomía y margen térmico. Una PC gamer necesita tiempos por cuadro consistentes, no solo un pico de FPS.</p><p>Preferí Configuración de Windows o un ajuste individual de bajo impacto cuando resuelva el problema. En un equipo administrado, consultá al responsable; no eludas políticas de la organización. Las etiquetas de riesgo de Gonix ayudan a comparar ajustes, pero incluso uno de bajo riesgo puede quitar una función que necesitás.</p>"
        ],
        [
          "power",
          "Contrapartidas de energía, latencia y hardware",
          "<p>Gonix v1.1.0 incluye el plan de máximo rendimiento, la desactivación de Core Parking, los cambios de prioridad de CPU del primer plano y la desactivación de optimizaciones de pantalla completa en su catálogo de alto riesgo. Los cambios en Core Parking pueden aumentar el consumo y la temperatura en reposo; el release restringe determinados cambios de energía en notebooks y ciertos Ryzen 9 X3D. Esas comprobaciones no garantizan un resultado seguro en toda PC.</p><p>HAGS puede mejorar o empeorar una carga concreta. Los cambios de Nagle son ajustes TCP experimentales, no una solución universal a la latencia de juegos. Microsoft recomienda mantener la suspensión selectiva USB en condiciones normales. Preferí el comportamiento energético predeterminado salvo que un problema específico y reproducible justifique probar un cambio. Consultá <a href=\"../optimizacion-gaming-windows-mitos-y-realidad/\" data-track-doc>la guía gaming</a> para medir el resultado.</p>"
        ],
        [
          "security",
          "No sacrifiques protecciones esenciales por una promesa de velocidad",
          "<p>Mantené las actualizaciones de seguridad, el firewall y la protección en tiempo real activos. No desactives Defender u otras protecciones solo porque un script o video prometa más FPS. El catálogo de privacidad de Gonix incluye un ajuste para detener el envío automático de muestras de Defender; no desactiva la protección en tiempo real, pero puede reducir la información disponible para el análisis en la nube.</p><p>Revisá el impacto de desactivar ubicación, apps en segundo plano o comentarios antes de aplicar un perfil amplio de privacidad. Algunas notificaciones y funciones que dependen de la ubicación pueden dejar de funcionar. Reducir datos de diagnóstico no equivale a anonimato. Consultá <a href=\"../privacidad-y-telemetria-en-windows/\" data-track-doc>la guía de privacidad</a> para conocer las diferencias y límites.</p>"
        ],
        [
          "irreversible",
          "Identificá qué operaciones no se pueden deshacer desde el historial",
          "<p>Eliminar aplicaciones es diferente de modificar el registro. Reinstalar un paquete no necesariamente restaura sus datos previos, aprovisionamiento o dependencias. La limpieza de temporales de Gonix también intenta vaciar la papelera y no es reversible.</p><p>Conservá un respaldo de archivos comprobado antes de borrar algo. Creá un punto de restauración cuando esté disponible, pero no lo confundas con un respaldo de archivos personales. Las reparaciones de red y Windows Update pueden interrumpir la conectividad o el mantenimiento; usalas solamente ante un problema diagnosticado. La <a href=\"../mantenimiento-y-recuperacion-de-windows/\" data-track-doc>guía de mantenimiento</a> explica cómo escalar la recuperación.</p>"
        ],
        [
          "stop",
          "Una regla práctica para saber cuándo detenerte",
          "<p>Antes de aplicar un ajuste, anotá el resultado esperado, cómo lo medirás y cómo lo desharás. Aplicá un solo cambio, reiniciá si corresponde, repetí la misma carga y revisá los efectos secundarios. Detenete cuando se resuelva el síntoma o el resultado no se distinga de la variación normal de las mediciones.</p><p>Si una función falla, revertí el último cambio registrado y comprobá el resultado antes de intentar otro. Si un cambio no se puede revertir o Windows queda inestable, usá el método de recuperación apropiado. No acumules más ajustes para compensar un fallo inexplicado. Revisá <a href=\"../como-revertir-ajustes-de-gonix/\" data-track-doc>las instrucciones de reversión</a> y <a href=\"../entender-perfiles-de-optimizacion-gonix/\" data-track-doc>el contenido de los perfiles</a> antes de elegir un conjunto de ajustes.</p>"
        ]
      ]
    }
  }
]);

module.exports = { languages, articles, author: { name: 'Gonix', url: repo } };
