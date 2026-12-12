# No window or desktop interaction. Exercise the viewer's actual event boundary.
$ErrorActionPreference = 'Stop'
$errors = $null
$ast = [Management.Automation.Language.Parser]::ParseFile(
    (Join-Path $PSScriptRoot 'spectator.ps1'), [ref]$null, [ref]$errors)
if ($errors) { throw $errors[0] }
$tick = $ast.Find({param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Invoke-SpectatorTick'}, $true)
if (!$tick) { throw 'Missing guarded viewer tick' }
. ([scriptblock]::Create($tick.Extent.Text))
$script:seen = 0
function Update-SpectatorFrame {
    $null = [IO.File]::ReadAllBytes($path)
    $script:seen++
}
# A directory gives the same Windows access denial as the reported ReadAllBytes.
$path = $PSScriptRoot
try { Update-SpectatorFrame; throw 'Expected access denied' } catch [UnauthorizedAccessException] {}
Invoke-SpectatorTick
$path = Join-Path $PSScriptRoot 'missing-spectator-frame.jpg'
Invoke-SpectatorTick
$path = $PSCommandPath
Invoke-SpectatorTick
if ($script:seen -ne 1) { throw 'Viewer did not recover' }
'PASS denied and missing frames skipped, following frame read'
