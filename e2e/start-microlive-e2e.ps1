# Starts microlive for the E2E run with the same Redis as the back (192.168.1.210).
# Asks for the Redis password without echoing it; it only lives in this process.
$sec = Read-Host 'Redis password (empty if none)' -AsSecureString
$plain = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec))
if ($plain) { $enc = [Uri]::EscapeDataString($plain); $env:REDIS_URL = "redis://:$enc@192.168.1.210:6379" }
else { $env:REDIS_URL = 'redis://192.168.1.210:6379' }
Remove-Variable plain, enc -ErrorAction SilentlyContinue
Set-Location C:\Proyectos\Jast\microlive
node dist/main
