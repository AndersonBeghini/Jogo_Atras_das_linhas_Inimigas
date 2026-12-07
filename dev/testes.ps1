# Roda os testes GUT headless.
# Sem argumentos: todos os testes em res://tests. Com -gtest=res://... roda só aquele arquivo.
$raiz = Split-Path -Parent $PSScriptRoot
$godot = Get-ChildItem (Join-Path $raiz 'ferramentas\godot') -Filter 'Godot_v4*_console.exe' | Select-Object -First 1
if (-not $godot) { Write-Error 'Godot não encontrado. Rode dev/baixar_ferramentas.ps1'; exit 2 }
& $godot.FullName --headless --path $raiz --import 2>&1 | Out-Null
$umArquivo = $args | Where-Object { $_ -like '-gtest=*' }
if ($umArquivo) { $gutArgs = @('-gexit') + $args }
else { $gutArgs = @('-gdir=res://tests', '-ginclude_subdirs', '-gexit') + $args }
& $godot.FullName --headless --path $raiz -s addons/gut/gut_cmdln.gd @gutArgs 2>&1 | ForEach-Object { "$_" }
exit $LASTEXITCODE
