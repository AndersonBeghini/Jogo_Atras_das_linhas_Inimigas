# Gera a arte e os sons do jogo (tools/gerar_arte.gd).
# Uso: powershell -File dev/gerar_arte.ps1 [pasta_com_pacotes_kenney_cc0]
# Roda duas vezes com importação no meio: na 2ª o tileset aponta para a textura importada.
$raiz = Split-Path -Parent $PSScriptRoot
$cc0 = if ($args.Count -gt 0) { $args[0] } else { Join-Path $raiz 'Temporarios\cc0' }
$godot = (Get-ChildItem (Join-Path $raiz 'ferramentas\godot') -Filter 'Godot_v4*_console.exe' | Select-Object -First 1).FullName
foreach ($i in 1..2) {
    & $godot --headless --path $raiz -s tools/gerar_arte.gd -- $cc0 2>&1 | ForEach-Object { "$_" } | Select-String -NotMatch '^\s*$'
    & $godot --headless --path $raiz --import 2>&1 | Out-Null
}
