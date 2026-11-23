[CmdletBinding()]
param([switch]$Restaurar)

$ErrorActionPreference = 'Stop'
$back = 'C:\Proyectos\Jast\BackJast'
$schema = Join-Path $back 'prisma\schema.prisma'
$minimum = if ($Restaurar) { 50 } else { 1 }
$sql = Join-Path $PSScriptRoot "e2e-min-followers-$minimum.sql"
foreach ($path in $schema, $sql) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Falta $path" }
}

Write-Host "Se cambiara lives.minFollowers a $minimum en la base configurada por Prisma para BackJast."
Write-Host "Desde $back"
Write-Host "npx prisma db execute --file `"$sql`" --schema `"$schema`""
$confirmation = Read-Host 'Escribe SI para aplicar el cambio'
if ($confirmation.Trim() -cne 'SI') {
    Write-Host 'Operacion cancelada.'
    return
}

Push-Location -LiteralPath $back
try {
    & npx.cmd prisma db execute --file $sql --schema $schema
    if ($LASTEXITCODE -ne 0) { throw "Prisma fallo ($LASTEXITCODE)." }
    Write-Host "Minimo configurado en $minimum. Comprueba /config y reinicia el back si sigue devolviendo el valor anterior."
} finally {
    Pop-Location
}
