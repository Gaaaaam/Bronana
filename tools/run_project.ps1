param(
    [string]$GodotPath = ""
)

$projectRoot = Split-Path -Parent $PSScriptRoot
$paths = @(
    $GodotPath,
    $env:BRONANA_GODOT,
    "D:\Tools\Godot-4.7.1\Godot_v4.7.1-stable_win64.exe"
)
$candidates = @($paths | Where-Object { $_ -and (Test-Path -LiteralPath $_) })

if ($candidates.Count -eq 0) {
    throw "找不到 Godot。请使用 -GodotPath 指定 Godot_v4.7.1-stable_win64.exe 的路径。"
}

& $candidates[0] --path $projectRoot
exit $LASTEXITCODE
