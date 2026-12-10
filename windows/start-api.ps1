$ErrorActionPreference = 'Stop'
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$Backend = Join-Path $ProjectRoot 'backend'
Set-Location $Backend
if (!(Test-Path '.env')) {
  Copy-Item '.env.example' '.env'
  Write-Host 'Created backend\.env. Add your MySQL password and a random JWT_SECRET, save, then run this script again.' -ForegroundColor Yellow
  Start-Process notepad.exe (Join-Path $Backend '.env')
  exit
}
if (!(Test-Path 'node_modules')) { npm install }
npm run dev
