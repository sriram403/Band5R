# The keyboard guard (the user, 2026-12-01: "tests take over my mouse and keyboard"). Godot activates its window when
# it opens, ~4 s before any game script can step aside (measured, tools/method/focus_watch.ps1). tools/run_game.sh
# starts this BEFORE a quiet test game (--playtest, not --show / --headless): for -Seconds it watches the foreground
# window every ~15 ms, and whenever a Godot process started after the guard has it, gives the keyboard back to the
# user's window (the first real, non-Godot window from the top). Writes -Ready once it is watching.
param([int]$Seconds = 40, [string]$Ready = "")
Add-Type -Name G -Namespace FG -MemberDefinition @'
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
[DllImport("user32.dll")] public static extern IntPtr GetTopWindow(IntPtr h);
[DllImport("user32.dll")] public static extern IntPtr GetWindow(IntPtr h, uint c);
[DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
[DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
[DllImport("user32.dll")] public static extern int GetWindowTextLength(IntPtr h);
[DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int i);
[DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
[DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool f);
[DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
[DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr h, int a, out int v, int s);
'@
$t0 = (Get-Date).AddSeconds(-1)
$godot = @{}       # pid -> is a test game started after the guard
function IsNewGame([uint32]$p) {
	if (-not $godot.ContainsKey($p)) {
		$g = $false
		try { $pr = Get-Process -Id $p -ErrorAction Stop; $g = ($pr.ProcessName -like "godot*") -and ($pr.StartTime -ge $t0) } catch {}
		$godot[$p] = $g
	}
	return $godot[$p]
}
function IsGodot([uint32]$p) {
	try { return (Get-Process -Id $p -ErrorAction Stop).ProcessName -like "godot*" } catch { return $false }
}
function UserWindow() {
	$w = [FG.G]::GetTopWindow([IntPtr]::Zero)
	while ($w -ne [IntPtr]::Zero) {
		$c = 0; [void][FG.G]::DwmGetWindowAttribute($w, 14, [ref]$c, 4)
		$p = [uint32]0; [void][FG.G]::GetWindowThreadProcessId($w, [ref]$p)
		if ([FG.G]::IsWindowVisible($w) -and -not [FG.G]::IsIconic($w) -and [FG.G]::GetWindowTextLength($w) -gt 0 -and
			-not ([FG.G]::GetWindowLong($w, -20) -band 0x08000088) -and $c -eq 0 -and -not (IsGodot $p)) { return $w }
		$w = [FG.G]::GetWindow($w, 2)
	}
	return [IntPtr]::Zero
}
if ($Ready -ne "") { Set-Content -Path $Ready -Value "ready" }
$sw = [Diagnostics.Stopwatch]::StartNew()
$me = [FG.G]::GetCurrentThreadId()
while ($sw.Elapsed.TotalSeconds -lt $Seconds) {
	$fg = [FG.G]::GetForegroundWindow()
	$p = [uint32]0
	$th = [FG.G]::GetWindowThreadProcessId($fg, [ref]$p)
	if ($fg -ne [IntPtr]::Zero -and (IsNewGame $p)) {
		$u = UserWindow
		if ($u -ne [IntPtr]::Zero) {
			# joined to the game's input queue, this process may hand the foreground on
			[void][FG.G]::AttachThreadInput($me, $th, $true)
			[void][FG.G]::SetForegroundWindow($u)
			[void][FG.G]::AttachThreadInput($me, $th, $false)
		}
	}
	Start-Sleep -Milliseconds 15
}
