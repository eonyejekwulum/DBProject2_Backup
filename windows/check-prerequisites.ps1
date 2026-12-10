Write-Host "Checking Anna's Flooring development prerequisites..." -ForegroundColor Cyan
foreach ($cmd in @('node','npm','mysql','httpd')) {
  $found = Get-Command $cmd -ErrorAction SilentlyContinue
  if ($found) { Write-Host "$cmd : $(& $cmd --version 2>$null | Select-Object -First 1)" -ForegroundColor Green }
  else { Write-Host "$cmd : not found in PATH (the application may still be installed)" -ForegroundColor Yellow }
}
