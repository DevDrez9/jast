[CmdletBinding()]
param(
    [string]$Serial,
    [switch]$Apagar
)

$ErrorActionPreference = 'Stop'
$adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
if (-not (Test-Path -LiteralPath $adb -PathType Leaf)) {
    throw "No se encontro adb en $adb"
}

function Invoke-Adb {
    & $adb @args
    if ($LASTEXITCODE -ne 0) {
        throw "adb fallo ($LASTEXITCODE): $($args -join ' ')"
    }
}

$devices = @(Invoke-Adb devices -l | ForEach-Object {
    if ($_ -match '^(\S+)\s+device(?:\s|$)') {
        $deviceSerial = $Matches[1]
        [pscustomobject]@{ Serial = $deviceSerial; Usb = $_ -match '(?:^|\s)usb:' }
    }
})
if ($Serial) {
    if ($Serial -cnotin $devices.Serial) { throw "Dispositivo $Serial ausente o sin autorizar." }
} elseif ($devices.Count -eq 1) {
    $Serial = $devices[0].Serial
} else {
    $usb = @($devices | Where-Object Usb)
    if (!$usb.Count) {
        $usb = @($devices | Where-Object { $_.Serial -notmatch ':\d+$|^emulator-|_adb-tls-' })
    }
    if ($usb.Count -ne 1) {
        $available = $devices.Serial -join ', '
        throw "Conecta y autoriza un telefono USB o usa -Serial. Dispositivos listos: $available"
    }
    $Serial = $usb[0].Serial
}

$ports = 4000, 4100, 3003, 7880
Write-Host "Dispositivo $Serial"
if ($Apagar) {
    $reverse = @(Invoke-Adb -s $Serial reverse --list)
    foreach ($port in $ports) {
        if ($reverse -match "(?:^|\s)tcp:${port}\s+tcp:\d+\s*$") {
            Invoke-Adb -s $Serial reverse --remove "tcp:$port"
        }
    }
    Invoke-Adb -s $Serial shell svc power stayon false
    Write-Host 'Reverse y stayon desactivados.'
    return
}

foreach ($port in $ports) {
    Invoke-Adb -s $Serial reverse "tcp:$port" "tcp:$port"
}
Invoke-Adb -s $Serial shell svc power stayon usb

$failed = @()
foreach ($url in "http://localhost:4000/health", "http://localhost:4100/v1/health") {

    try {
        $response = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 10
        Write-Host "$url HTTP $($response.StatusCode)"
    } catch {
        $failed += $url
        Write-Warning "$url fallo. $($_.Exception.Message)"
    }
}
Write-Host 'En el telefono, abre el menu de la app, desactiva modo demo y selecciona modo servidor.'
Write-Host 'Usa http://localhost:4000 como URL del servidor.'
if ($failed.Count) { throw "Health fallido: $($failed -join ', ')" }
