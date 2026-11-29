<#
.SYNOPSIS
    Builds MSIX packages (x64 and ARM64) for the F1Speed Feed Read Command Palette
    extension — either a locally-installable, self-signed test package, or an
    unsigned package ready to upload to Partner Center once this app has a real
    Microsoft Store identity.
.DESCRIPTION
    Command Palette only discovers extensions through Windows' AppExtensionCatalog,
    which enumerates *installed packages* that declare the com.microsoft.commandpalette
    app extension in their manifest — it does not scan COM registry entries. So unlike
    a typical Win32 app, this extension has to ship as a real MSIX package, not a plain
    EXE installer, even outside the Store.

    Same pattern as this author's other project (glass-ledge/build/build-msix.ps1):
    -TestSign produces a self-signed package you can install on this PC to try it.
    Without it, you get the bare unsigned package Partner Center expects you to
    upload — Partner Center / the Store signs it for you, so end users never have
    to trust a certificate at all, unlike the self-signed sideload path.

    Package.appxmanifest currently has a LOCAL DEV identity (Name="F1RssFeedRead",
    Publisher="CN=dah007") — nobody has reserved a real Store identity for this
    app yet. Building without -TestSign while that's still true would produce an
    unsigned package nobody could install (and that must never be uploaded to
    Partner Center under this identity), so the script forces -TestSign on in
    that case and warns you. See store-publishing.md for how to reserve a real
    identity and swap it in.
.PARAMETER TestSign
    Produce a self-signed copy installable on this PC. Forced on while
    Package.appxmanifest still has the local dev identity.
#>

param(
    [string]$Configuration = "Release",
    [string]$Version = "0.0.1",
    [string]$CertSubject = "CN=dah007",
    [switch]$TestSign
)

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

$projectPath = Join-Path $PSScriptRoot "..\F1RssFeedRead\F1RssFeedRead.csproj"
$manifestPath = Join-Path $PSScriptRoot "..\F1RssFeedRead\Package.appxmanifest"
if (-not (Test-Path $projectPath)) {
    Write-Error "Project file not found at '$projectPath'"
    exit 1
}

# --- Identity guard: is this still the local dev identity, or a real reserved one? ---
$devIdentityName = "F1RssFeedRead"
$devPublisher = "CN=dah007"
[xml]$manifestXml = Get-Content $manifestPath
$identity = $manifestXml.Package.Identity
$isDevIdentity = ($identity.Name -eq $devIdentityName) -and ($identity.Publisher -eq $devPublisher)

if ($isDevIdentity -and -not $TestSign) {
    Write-Warning "Package.appxmanifest still has the local dev identity ($devPublisher) — no Store identity has been reserved yet. Forcing -TestSign; this package must never be uploaded to Partner Center."
    $TestSign = $true
}
if (-not $isDevIdentity -and -not $TestSign) {
    Write-Host "Building an UNSIGNED package for Partner Center upload (identity: $($identity.Publisher))." -ForegroundColor Yellow
}

$outDir = Join-Path $PSScriptRoot "Release"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

# --- Certificate: only needed for a self-signed test build ---
$signingArgs = @()
if ($TestSign) {
    $cert = Get-ChildItem Cert:\CurrentUser\My -CodeSigningCert |
        Where-Object { $_.Subject -eq $CertSubject } |
        Sort-Object NotAfter -Descending |
        Select-Object -First 1

    if (-not $cert) {
        Write-Host "No existing signing certificate found for '$CertSubject' — creating one." -ForegroundColor Yellow
        $cert = New-SelfSignedCertificate -Type Custom -Subject $CertSubject `
            -KeyUsage DigitalSignature -FriendlyName "F1Speed Feed Read Code Signing" `
            -CertStoreLocation "Cert:\CurrentUser\My" `
            -TextExtension @("2.5.29.37={text}1.3.6.1.5.5.7.3.3", "2.5.29.19={text}")
    }

    Write-Host "Using signing certificate: $($cert.Thumbprint) ($($cert.Subject))" -ForegroundColor Cyan

    $cerPath = Join-Path $outDir "F1SpeedFeedRead.cer"
    Export-Certificate -Cert $cert -FilePath $cerPath -Force | Out-Null

    $signingArgs = @(
        "-p:AppxPackageSigningEnabled=true"
        "-p:PackageCertificateThumbprint=$($cert.Thumbprint)"
    )
}
else {
    $signingArgs = @("-p:AppxPackageSigningEnabled=false")
}

# --- Build a package per architecture ---
# MSBuild's Platform moniker for MSIX packaging is "ARM64" (uppercase), not the
# .NET RID "arm64" used elsewhere (e.g. RuntimeIdentifiers in the .csproj).
$architectures = @{
    "x64"   = "x64"
    "ARM64" = "arm64"
}

foreach ($platform in $architectures.Keys) {
    Write-Host "`n=== Packaging $platform ===" -ForegroundColor Cyan

    dotnet publish $projectPath -c $Configuration `
        -p:Platform=$platform `
        -p:SelfContained=true `
        -p:Version=$Version `
        -p:GenerateAppxPackageOnBuild=true `
        -p:UapAppxPackageBuildMode=SideloadOnly `
        -p:AppxBundle=Never `
        -p:AppxPackageDir="$outDir\$platform\" `
        @signingArgs
    if ($LASTEXITCODE -ne 0) {
        Write-Error "dotnet publish/package failed for $platform"
        exit 1
    }

    Write-Host "=== $platform complete ===" -ForegroundColor Green
}

Write-Host "`nPackages in '$outDir':" -ForegroundColor Cyan
Get-ChildItem -Path $outDir -Filter "*.msix" -Recurse | ForEach-Object { Write-Host "  $($_.FullName.Substring($outDir.Length + 1))" }

if ($TestSign) {
    Write-Host "  F1SpeedFeedRead.cer  (give this to users to trust before installing)"
}
else {
    Write-Host "`nThese are UNSIGNED — upload them to Partner Center as-is; the Store signs them." -ForegroundColor Yellow
}
