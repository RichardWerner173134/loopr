param(
    [ValidateSet('run', 'phone', 'emulator', 'install', 'devices', 'ui', 'test', 'apk')]
    [string]$Task = 'run'
)

$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

$localFlutter = Join-Path $env:USERPROFILE 'develop\flutter\bin'
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    $env:PATH = "$localFlutter;$env:PATH"
}

$sdk = $env:ANDROID_HOME ? $env:ANDROID_HOME : (Join-Path $env:LOCALAPPDATA 'Android\Sdk')
$adb = Join-Path $sdk 'platform-tools\adb.exe'
$emulator = Join-Path $sdk 'emulator\emulator.exe'

function Get-ConnectedDevices {
    & $adb devices | Select-Object -Skip 1 | Where-Object { $_ -match '^(\S+)\s+(\S+)' } | ForEach-Object {
        [pscustomobject]@{ Id = $Matches[1]; State = $Matches[2]; IsEmulator = $Matches[1] -like 'emulator-*' }
    }
}

function Find-Phone {
    Get-ConnectedDevices | Where-Object { -not $_.IsEmulator } | Sort-Object { $_.State -ne 'device' } | Select-Object -First 1
}

function Get-PhoneId {
    $phone = Find-Phone
    if (-not $phone) {
        throw 'Kein Handy gefunden. USB-Debugging einschalten, Datenkabel benutzen, USB-Modus "Dateiübertragung" wählen.'
    }
    if ($phone.State -ne 'device') {
        throw "Das Handy ist noch nicht freigegeben ($($phone.State)). Handy entsperren und USB-Debugging erlauben."
    }
    $phone.Id
}

function Get-RunningEmulatorId {
    Get-ConnectedDevices | Where-Object { $_.IsEmulator -and $_.State -eq 'device' } | Select-Object -First 1 -ExpandProperty Id
}

function Get-EmulatorId {
    $running = Get-RunningEmulatorId
    if ($running) { return $running }
    $avd = & $emulator -list-avds | Select-Object -First 1
    if (-not $avd) { throw 'Es ist kein Emulator eingerichtet.' }
    Write-Host "Starte Emulator $avd ..."
    Start-Process $emulator -ArgumentList '-avd', $avd
    $deadline = (Get-Date).AddMinutes(5)
    while ((Get-Date) -lt $deadline) {
        $id = Get-RunningEmulatorId
        if ($id -and (& $adb -s $id shell getprop sys.boot_completed) -eq '1') { return $id }
        Start-Sleep -Seconds 2
    }
    throw 'Der Emulator ist nach 5 Minuten noch nicht bereit.'
}

function Show-Devices {
    $devices = @(Get-ConnectedDevices)
    if ($devices) { $devices | Format-Table -AutoSize | Out-Host }
    $phone = Get-PhoneId
    Write-Host "Handy bereit: $phone"
}

function Test-UiOnEmulator {
    $maestro = Join-Path $env:USERPROFILE 'develop\maestro\bin\maestro.bat'
    if (-not (Test-Path $maestro)) { throw "Maestro fehlt: $maestro (siehe docs/tooling.md)" }
    $env:JAVA_HOME = (flutter config --machine | ConvertFrom-Json).'jdk-dir'
    $env:ANDROID_HOME = $sdk
    $env:MAESTRO_CLI_NO_ANALYTICS = '1'
    $device = Get-EmulatorId
    flutter build apk --debug --target-platform android-x64
    if ($LASTEXITCODE -ne 0) { return }
    & $adb -s $device install -r 'build\app\outputs\flutter-apk\app-debug.apk'
    if ($LASTEXITCODE -ne 0) { return }
    & $maestro --device $device test .maestro
}

function Install-ReleaseOnPhone {
    $phone = Get-PhoneId
    flutter build apk --release
    if ($LASTEXITCODE -ne 0) { return }
    & $adb -s $phone install -r 'build\app\outputs\flutter-apk\app-release.apk'
    if ($LASTEXITCODE -ne 0) { return }
    & $adb -s $phone shell am start -n app.loopr.loopr/.MainActivity
}

switch ($Task) {
    'run' {
        $device = (Find-Phone) ? (Get-PhoneId) : (Get-EmulatorId)
        flutter run -d $device
    }
    'phone' { $device = Get-PhoneId; flutter run -d $device }
    'emulator' { $device = Get-EmulatorId; flutter run -d $device }
    'install' { Install-ReleaseOnPhone }
    'devices' { Show-Devices }
    'ui' { Test-UiOnEmulator }
    'test' {
        flutter analyze
        $analyzeExit = $LASTEXITCODE
        flutter test
        if ($analyzeExit -ne 0) { exit $analyzeExit }
    }
    'apk' {
        flutter build apk --release
    }
}
exit $LASTEXITCODE
