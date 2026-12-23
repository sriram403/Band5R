# How busy the PC is right now, one line: "<CPU %>|<another game or heavy program, ...>".
# Any Godot counts as a game; heavy = a program using a whole processor core or more.
# Reads only, ~2-3 s. Used by tools/run_test.sh before and after a run.
$before = @{}
Get-Process | ForEach-Object { if ($null -ne $_.CPU) { $before[$_.Id] = $_.CPU } }
$clock = [Diagnostics.Stopwatch]::StartNew()
$cpu = [int](Get-CimInstance Win32_Processor | Measure-Object LoadPercentage -Average).Average
if ($clock.ElapsedMilliseconds -lt 800) { Start-Sleep -Milliseconds (800 - $clock.ElapsedMilliseconds) }
$after = Get-Process
$secs = $clock.Elapsed.TotalSeconds
$found = foreach ($p in $after) {
	if ($p.Id -eq 0 -or $p.Id -eq $PID -or $p.ProcessName -like '*_console') { continue }
	$cores = 0
	if ($null -ne $p.CPU -and $before.ContainsKey($p.Id)) { $cores = ($p.CPU - $before[$p.Id]) / $secs }
	if ($p.ProcessName -like 'Godot*') { "$($p.ProcessName) (a game)" }
	elseif ($cores -ge 1) { '{0} ({1:0.0} cores)' -f $p.ProcessName, $cores }
}
"$cpu|" + (($found | Select-Object -Unique) -join ', ')
