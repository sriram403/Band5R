# Does a test run disturb the user's desktop? (the user, 2026-12-01: "tests take over my mouse and keyboard and
# pop in front"). Samples every ~50 ms until -Seconds: the foreground window's process, whether any game window
# (godot*) is the foreground or sits ABOVE the foreground window in the z-order (= popped in front), and whether
# the mouse cursor is clipped (captured). Writes one line per change and a summary:
#   FOCUS_WATCH fg_game=<samples a game had focus> longest_ms=<longest stretch> above=<samples a game sat above the user's window> clip=<n> samples=<n>
# Fail on foreground, overlap or a newly confined cursor. Never alter desktop input.
#   powershell -NoProfile -File tools/method/focus_watch.ps1 -Seconds 60 -Out notes/focus/watch.log
param([int]$Seconds = 60, [string]$Out = "", [int]$MaxMs = 0, [switch]$SimulateGrab)
Add-Type -Name F -Namespace FW -MemberDefinition @'
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern IntPtr GetWindow(IntPtr h, uint c);
[DllImport("user32.dll")] public static extern IntPtr GetTopWindow(IntPtr h);
[DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
[DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
[DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
[DllImport("user32.dll")] public static extern bool GetClipCursor(out RECT r);
[DllImport("user32.dll")] public static extern int GetSystemMetrics(int i);
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
public struct RECT { public int L, T, R, B; }
'@
$names = @{}
function ProcOf([IntPtr]$h) {
	$p = [uint32]0
	[void][FW.F]::GetWindowThreadProcessId($h, [ref]$p)
	if (-not $names.ContainsKey($p)) {
		try { $names[$p] = (Get-Process -Id $p -ErrorAction Stop).ProcessName } catch { return "?" }
	}
	return $names[$p]
}
function Log([string]$s) {
	$line = "$(Get-Date -Format HH:mm:ss.fff) $s"
	Write-Output $line
	if ($Out -ne "") { Add-Content -Path $Out -Value $line }
}
$fgGame = 0; $above = 0; $clip = 0; $n = 0; $last = ""; $runMs = 0.0; $longMs = 0.0; $since = -1.0
$sw = [Diagnostics.Stopwatch]::StartNew()
$vw = [FW.F]::GetSystemMetrics(78); $vh = [FW.F]::GetSystemMetrics(79)
$initial = New-Object FW.F+RECT
if (-not [FW.F]::GetClipCursor([ref]$initial)) { throw "Cannot inspect cursor" }
while ($sw.Elapsed.TotalSeconds -lt $Seconds) {
	$n++
	$fg = [FW.F]::GetForegroundWindow()
	$fgp = ProcOf $fg
	$isGame = ($fgp -like "godot*") -or ($SimulateGrab -and $n -eq 1)
	if ($isGame) { $fgGame++; if ($since -lt 0) { $since = $sw.Elapsed.TotalMilliseconds }; $runMs = $sw.Elapsed.TotalMilliseconds - $since; if ($runMs -gt $longMs) { $longMs = $runMs } } else { $since = -1.0 }
	# a visible, on-screen game window above the foreground window in the z-order = popped in front of the user
	$up = ""
	if (-not $isGame -and $fg -ne [IntPtr]::Zero) {
		$w = [FW.F]::GetTopWindow([IntPtr]::Zero)
		while ($w -ne [IntPtr]::Zero -and $w -ne $fg) {
			if ([FW.F]::IsWindowVisible($w) -and -not [FW.F]::IsIconic($w)) {
				$r = New-Object FW.F+RECT
				[void][FW.F]::GetWindowRect($w, [ref]$r)
				if ($r.L -lt 3000 -and ($r.R - $r.L) -gt 200 -and ((ProcOf $w) -like "godot*")) { $up = "$w"; break }
			}
			$w = [FW.F]::GetWindow($w, 2)
		}
	}
	if ($up -ne "") { $above++ }
	$c = New-Object FW.F+RECT
	if (-not [FW.F]::GetClipCursor([ref]$c)) { throw "Cannot inspect cursor" }
	$clipped = ($c.R - $c.L) -lt $vw -or ($c.B - $c.T) -lt $vh
	if ($clipped -and ($c.L -ne $initial.L -or $c.R -ne $initial.R -or $c.T -ne $initial.T -or $c.B -ne $initial.B)) { $clip++ }
	$state = "fg=$fgp game_fg=$isGame game_above=$($up -ne '') clipped=$clipped"
	if ($state -ne $last) { Log $state; $last = $state }
	Start-Sleep -Milliseconds 40
}
Log ("FOCUS_WATCH fg_game=$fgGame longest_ms={0:N0} above=$above clip=$clip samples=$n" -f $longMs)
if ($n -eq 0 -or $clip -gt 0 -or ($MaxMs -eq 0 -and $fgGame -gt 0) -or $longMs -gt $MaxMs -or $above -gt 0) { exit 1 } else { exit 0 }
