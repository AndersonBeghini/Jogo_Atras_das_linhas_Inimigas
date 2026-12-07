# Roda os testes GUT headless.
# Sem argumentos: todos os testes em res://tests. Com -gtest=res://... roda só aquele arquivo.
$raiz = Split-Path -Parent $PSScriptRoot
$godot = Get-ChildItem (Join-Path $raiz 'ferramentas\godot') -Filter 'Godot_v4*_console.exe' | Select-Object -First 1
if (-not $godot) { Write-Error 'Godot não encontrado. Rode dev/baixar_ferramentas.ps1'; exit 2 }
& $godot.FullName --headless --path $raiz --import 2>&1 | Out-Null
$umArquivo = $args | Where-Object { $_ -like '-gtest=*' }
if ($umArquivo) { $gutArgs = @('-gexit') + $args }
else { $gutArgs = @('-gdir=res://tests', '-ginclude_subdirs', '-gexit') + $args }
$saida = & $godot.FullName --headless --path $raiz -s addons/gut/gut_cmdln.gd @gutArgs 2>&1 | ForEach-Object { "$_" }
$codigo = $LASTEXITCODE
$saida
# O GUT devolve 0 quando um script de teste não compila: tratamos erro de script como falha.
if ($saida | Select-String -SimpleMatch 'SCRIPT ERROR') { Write-Output 'FALHA: erro de script durante os testes.'; exit 1 }
if (-not ($saida | Select-String -SimpleMatch 'All tests passed')) { if ($codigo -eq 0) { $codigo = 1 } }
exit $codigo
