# Baixa as ferramentas de desenvolvimento para ferramentas/ (fora do git) e o GUT para addons/gut.
# Idempotente: pula o que já existe.
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$raiz = Split-Path -Parent $PSScriptRoot
$ferr = Join-Path $raiz 'ferramentas'
$tmp = Join-Path $raiz 'Temporarios\downloads'
New-Item -ItemType Directory -Force $ferr, $tmp | Out-Null

$GODOT_VER = '4.7.2'
$GUT_VER = '9.7.1'
$GIT_URL = 'https://github.com/git-for-windows/git/releases/download/v2.56.1.windows.2/PortableGit-2.56.1.2-64-bit.7z.exe'
$base = "https://github.com/godotengine/godot/releases/download/$GODOT_VER-stable"

function Get-Arquivo($url, $destino) {
    if (-not (Test-Path $destino)) {
        Write-Host "Baixando $url"
        Invoke-WebRequest -Uri $url -OutFile "$destino.parcial"
        Move-Item "$destino.parcial" $destino
    }
}

# Godot (editor) em modo autocontido: _sc_ faz o editor guardar dados e templates em editor_data/
$godotDir = Join-Path $ferr 'godot'
if (-not (Test-Path (Join-Path $godotDir "Godot_v$GODOT_VER-stable_win64_console.exe"))) {
    $zip = Join-Path $tmp "godot.zip"
    Get-Arquivo "$base/Godot_v$GODOT_VER-stable_win64.exe.zip" $zip
    Expand-Archive $zip -DestinationPath $godotDir -Force
}
New-Item -ItemType File -Force (Join-Path $godotDir '_sc_') | Out-Null

# Templates de exportação
$tplDir = Join-Path $godotDir "editor_data\export_templates\$GODOT_VER.stable"
if (-not (Test-Path (Join-Path $tplDir 'windows_release_x86_64.exe'))) {
    $tpz = Join-Path $tmp "templates.tpz"
    Get-Arquivo "$base/Godot_v$GODOT_VER-stable_export_templates.tpz" $tpz
    $ext = Join-Path $tmp 'templates'
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    if (Test-Path $ext) { Remove-Item -Recurse -Force $ext }
    [System.IO.Compression.ZipFile]::ExtractToDirectory($tpz, $ext)
    New-Item -ItemType Directory -Force $tplDir | Out-Null
    Copy-Item (Join-Path $ext 'templates\*') $tplDir -Recurse -Force
    Remove-Item -Recurse -Force $ext
}

# Git portátil (só se não houver git no PATH)
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    $gitDir = Join-Path $ferr 'git'
    if (-not (Test-Path (Join-Path $gitDir 'cmd\git.exe'))) {
        $sfx = Join-Path $tmp 'portablegit.7z.exe'
        Get-Arquivo $GIT_URL $sfx
        & $sfx -y "-o$gitDir" | Out-Null
    }
}

# GUT
$gutDir = Join-Path $raiz 'addons\gut'
if (-not (Test-Path (Join-Path $gutDir 'gut_cmdln.gd'))) {
    $gz = Join-Path $tmp 'gut.zip'
    Get-Arquivo "https://github.com/bitwes/Gut/archive/refs/tags/v$GUT_VER.zip" $gz
    $ext = Join-Path $tmp 'gut'
    if (Test-Path $ext) { Remove-Item -Recurse -Force $ext }
    Expand-Archive $gz -DestinationPath $ext -Force
    New-Item -ItemType Directory -Force (Join-Path $raiz 'addons') | Out-Null
    Copy-Item (Join-Path $ext "Gut-$GUT_VER\addons\gut") (Join-Path $raiz 'addons') -Recurse -Force
    Remove-Item -Recurse -Force $ext
}
Write-Host 'Ferramentas prontas.'
