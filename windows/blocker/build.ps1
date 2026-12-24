<#
    Publishes the FocusGuard blocker helper.

    The Flutter app looks for FocusGuardBlocker.exe beside focus_guard.exe,
    in a "blocker" folder next to it, and — while you develop with
    `flutter run` — in windows/blocker/dist and windows/blocker/publish.

    Usage:  powershell -ExecutionPolicy Bypass -File windows/blocker/build.ps1
#>

$ErrorActionPreference = 'Stop'

Push-Location $PSScriptRoot
try {
    dotnet publish FocusGuardBlocker.csproj `
        -c Release `
        -r win-x64 `
        --self-contained false `
        -p:PublishSingleFile=true `
        -o dist
}
finally {
    Pop-Location
}

Write-Host ''
Write-Host 'FocusGuardBlocker.exe -> windows/blocker/dist'
Write-Host 'Needs the .NET 8 desktop runtime. Publish with --self-contained true'
Write-Host 'if the machine has no runtime installed.'
