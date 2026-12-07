# Roda todos os testes e, se passarem, exporta build/windows/AtrasDasLinhasInimigas.exe
$raiz = Split-Path -Parent $PSScriptRoot
& powershell -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'testes.ps1') | Select-Object -Last 3
if ($LASTEXITCODE -ne 0) { Write-Error 'Testes falharam: exportação cancelada.'; exit 1 }
$godot = (Get-ChildItem (Join-Path $raiz 'ferramentas\godot') -Filter 'Godot_v4*_console.exe' | Select-Object -First 1).FullName
New-Item -ItemType Directory -Force (Join-Path $raiz 'build\windows') | Out-Null
$saida = Join-Path $raiz 'build\windows\AtrasDasLinhasInimigas.exe'
& $godot --headless --path $raiz --export-release 'Windows Desktop' $saida 2>&1 | ForEach-Object { "$_" } | Select-String -Pattern 'ERROR|WARNING|error' | Select-Object -First 20
if (-not (Test-Path $saida)) { Write-Error 'Exportação não gerou o .exe'; exit 1 }
$mb = [math]::Round((Get-Item $saida).Length / 1MB, 1)
Write-Output "Exportado: $saida ($mb MB)"
exit 0
