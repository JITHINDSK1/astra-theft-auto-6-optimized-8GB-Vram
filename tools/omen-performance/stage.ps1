# Install into its own subtree after all LARP sessions have ended.
param([Parameter(Mandatory)][string]$InstallRoot)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $InstallRoot).Path
$runtime = Join-Path $root 'Performance'
$entry = Join-Path $root 'Play-Performance.cmd'
$build = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../../target/release/larp.exe')).Path
function AssertGameClosed {
    if (Get-Process larp -ErrorAction SilentlyContinue) {
        throw 'LARP is running. Close it normally before deployment.'
    }
}
function CopyTree([string]$from,[string]$to,[string[]]$exclude = @()) {
    $args_ = @($from,$to,'/E','/XJ','/R:1','/W:1','/NFL','/NDL','/NP','/NJH','/NJS')
    if ($exclude.Count) { $args_ += '/XF'; $args_ += $exclude }
    & robocopy @args_
    if ($LASTEXITCODE -gt 7) { throw "Failed to copy $from ($LASTEXITCODE)." }
}
AssertGameClosed
if ((Test-Path -LiteralPath $runtime) -or (Test-Path -LiteralPath $entry)) {
    throw 'A performance installation or launcher already exists.'
}
$stage = Join-Path $root ('.performance-stage-' + [guid]::NewGuid())
[void][IO.Directory]::CreateDirectory($stage)
$data = Join-Path $root 'data'
if ((Get-Item -LiteralPath $data).Attributes -band [IO.FileAttributes]::ReparsePoint -or
    (Get-ChildItem -LiteralPath $data -Recurse -Force -Attributes ReparsePoint | Select-Object -First 1)) {
    throw 'A linked data path requires a separate save copy before installing.'
}
CopyTree (Join-Path $root 'bin') (Join-Path $stage 'bin') @('larp.exe','*.ps1')
CopyTree (Join-Path $root 'cache-optimized') (Join-Path $stage 'cache')
AssertGameClosed
CopyTree $data (Join-Path $stage 'data')
$settings = Join-Path $stage 'data/7952987A/settings.ini'
Copy-Item -LiteralPath $settings -Destination ($settings + '.before-performance')
$content = [IO.File]::ReadAllText($settings)
$profile = [ordered]@{
    resolution='1920x1080'; upscaler='dlss'; upscaler_mode='quality'; upscaler_sharpening='off';
    frame_generation='off'; texture_detail='full'; scaling_mode='1/1'; motion_blur='off';
    volumetrics_quality='medium'; rt_dynamic_shadows='off'
}
foreach ($key in $profile.Keys) {
    $line = [regex]::new("(?m)^$key = [^\r\n]+")
    if ($line.Matches($content).Count -ne 1) { throw "Unexpected setting count for $key" }
    $content = $line.Replace($content, "$key = " + $profile[$key])
}
[IO.File]::WriteAllText($settings,$content,[Text.UTF8Encoding]::new($false))
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'launch.ps1') -Destination $stage
$exe = Join-Path $stage 'bin/larp.exe'
AssertGameClosed
Copy-Item -LiteralPath $build -Destination $exe
if ((Get-FileHash $exe).Hash -ne (Get-FileHash $build).Hash) { throw 'Executable copy verification failed.' }
Move-Item -LiteralPath $stage -Destination $runtime
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Play-Performance.cmd') -Destination $entry
Write-Host "Installed $entry"
