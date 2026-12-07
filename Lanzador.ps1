#Requires -Version 5.1
param(
    [switch]$VerifyProvenance,
    [string]$ReleaseTag
)

& {
    $launcherPath = $MyInvocation.MyCommand.ScriptBlock.File

    function Invoke-GonixLauncher {
        $ErrorActionPreference = 'Stop'
        $ProgressPreference = 'SilentlyContinue'
        if ($ReleaseTag -and $ReleaseTag -cnotmatch '^v[0-9]+\.[0-9]+\.[0-9]+(?:-[0-9A-Za-z]+(?:[.-][0-9A-Za-z]+)*)?$') {
            Write-Host '  [X] Indicá un tag publicado con formato vMAJOR.MINOR.PATCH[-prerelease].' -ForegroundColor Red
            return 2
        }
        $esAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
            [Security.Principal.WindowsBuiltInRole]::Administrator
        )
        if (-not $esAdmin) {
            Write-Host '  [X] Abrí PowerShell como administrador y volvé a ejecutar el comando de instalación.' -ForegroundColor Red
            return 1
        }

        [Net.ServicePointManager]::SecurityProtocol =
            [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

        $repo = 'ggonn-arg/gonix'
        $apiUrl = if ($ReleaseTag) { "https://api.github.com/repos/$repo/releases/tags/$ReleaseTag" }
        else { "https://api.github.com/repos/$repo/releases/latest" }
        $powershellExe = Join-Path ([Environment]::SystemDirectory) 'WindowsPowerShell\v1.0\powershell.exe'

        $workspace = $null
        try {
            try {
                $release = Invoke-RestMethod -Uri $apiUrl -Headers @{
                    Accept = 'application/vnd.github+json'
                    'User-Agent' = 'Gonix'
                }
            }
            catch {
                if ($_.Exception.Response -and [int]$_.Exception.Response.StatusCode -eq 404) {
                    throw 'No hay un Release publicado de Gonix. El lanzador requiere un Release con gonix.zip y su SHA-256.'
                }
                throw
            }

            $zipAsset = @($release.assets | Where-Object { $_.name -ceq 'gonix.zip' }) | Select-Object -First 1
            $checksumAsset = @($release.assets | Where-Object { $_.name -ceq 'gonix.zip.sha256' }) | Select-Object -First 1
            if (-not $zipAsset -or -not $checksumAsset) {
                throw "El Release '$($release.tag_name)' no contiene gonix.zip y gonix.zip.sha256."
            }
            if (($ReleaseTag -and $release.tag_name -cne $ReleaseTag) -or
                (-not $ReleaseTag -and $release.tag_name -cnotmatch '^v[0-9]+\.[0-9]+\.[0-9]+$')) {
                throw 'GitHub no devolvió el tag de versión solicitado.'
            }
            foreach ($asset in @($zipAsset, $checksumAsset)) {
                $uri = [Uri]$asset.browser_download_url
                $assetPath = "/$repo/releases/download/$($release.tag_name)/$($asset.name)"
                if ($uri.Scheme -cne 'https' -or $uri.Host -cne 'github.com' -or
                    -not $uri.IsDefaultPort -or $uri.UserInfo -or $uri.Query -or $uri.Fragment -or
                    $uri.AbsolutePath -ne $assetPath) {
                    throw "GitHub devolvió una URL de descarga no válida para '$($asset.name)'."
                }
            }

            $systemTemp = Join-Path ([Environment]::GetFolderPath('Windows')) 'Temp'
            $tempDirectory = Get-Item -LiteralPath $systemTemp -Force
            if (-not $tempDirectory.PSIsContainer -or ($tempDirectory.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                throw 'La carpeta temporal de Windows no es un directorio seguro.'
            }
            $workspacePath = Join-Path $tempDirectory.FullName ('gonix-' + [guid]::NewGuid().ToString('N'))
            $acl = [Security.AccessControl.DirectorySecurity]::new()
            $acl.SetSecurityDescriptorSddlForm('O:BAD:P(A;OICI;FA;;;BA)(A;OICI;FA;;;SY)')
            if ($PSVersionTable.PSEdition -eq 'Core') {
                [IO.FileSystemAclExtensions]::Create([IO.DirectoryInfo]::new($workspacePath), $acl)
            }
            else {
                [void][IO.Directory]::CreateDirectory($workspacePath, $acl)
            }
            $workspace = $workspacePath
            $zip = Join-Path $workspace 'gonix.zip'
            $checksumFile = Join-Path $workspace 'gonix.zip.sha256'
            $base = Join-Path $workspace 'package'
            Invoke-WebRequest -Uri $zipAsset.browser_download_url -OutFile $zip -UseBasicParsing
            Invoke-WebRequest -Uri $checksumAsset.browser_download_url -OutFile $checksumFile -UseBasicParsing

            $checksum = Get-Content -LiteralPath $checksumFile -Raw -Encoding ASCII
            if ($checksum -notmatch '^\s*([A-Fa-f0-9]{64})\s+\*?gonix\.zip\s*$') {
                throw 'El archivo gonix.zip.sha256 tiene un formato inválido.'
            }
            $expectedHash = $Matches[1].ToUpperInvariant()
            $actualHash = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToUpperInvariant()
            if ($actualHash -cne $expectedHash) { throw 'El SHA-256 de gonix.zip no coincide con el publicado.' }

            if ($VerifyProvenance) {
                $gh = Join-Path ([Environment]::GetFolderPath('ProgramFiles')) 'GitHub CLI\gh.exe'
                if (-not (Test-Path -LiteralPath $gh -PathType Leaf)) {
                    throw 'Instalá GitHub CLI en Program Files o verificá el ZIP manualmente según el README.'
                }
                & $gh attestation verify $zip --repo $repo --signer-workflow "$repo/.github/workflows/release.yml" --source-ref "refs/tags/$($release.tag_name)"
                if ($LASTEXITCODE -ne 0) { throw 'No se pudo verificar la procedencia del paquete.' }
            }

            Expand-Archive -LiteralPath $zip -DestinationPath $base -Force
            $entryPoint = Join-Path $base 'Gonix.ps1'
            if (-not (Test-Path -LiteralPath $entryPoint -PathType Leaf)) {
                throw "El Release '$($release.tag_name)' no contiene Gonix.ps1 en la raíz del paquete."
            }

            Write-Host "  Ejecutando Gonix desde el Release $($release.tag_name) (SHA-256 verificado)..." -ForegroundColor Cyan
            $argumentos = '-NoProfile -File "{0}"' -f $entryPoint
            $proceso = Start-Process -FilePath $powershellExe -ArgumentList $argumentos -NoNewWindow -Wait -PassThru
            return $proceso.ExitCode
        }
        catch {
            Write-Host "  [X] $($_.Exception.Message)" -ForegroundColor Red
            Read-Host '  Enter para salir' | Out-Null
            return 1
        }
        finally {
            if ($workspace -and [IO.Path]::GetDirectoryName($workspace) -eq $tempDirectory.FullName -and
                [IO.Path]::GetFileName($workspace) -match '^gonix-[0-9a-f]{32}$') {
                Remove-Item -LiteralPath $workspace -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
    }

    $code = Invoke-GonixLauncher
    if ($launcherPath) { exit $code }
    $global:LASTEXITCODE = $code
}
