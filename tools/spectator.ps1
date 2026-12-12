param([string]$Folder, [int]$OwnerId, [string]$Label)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -Name Window -Namespace Spectator -MemberDefinition @'
[DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr hwnd, int index);
[DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr hwnd, int index, int value);
[DllImport("user32.dll")] public static extern bool IsIconic(IntPtr hwnd);
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
'@
$owner = [Diagnostics.Process]::GetProcessById($OwnerId)
$request = Join-Path $Folder 'watch'
$frame = Join-Path $Folder 'frame.jpg'
$form = New-Object Windows.Forms.Form
$form.Text = "Finding Naresh | $Label"
$game = Get-ChildItem "$PSScriptRoot\godot\Godot*_win64.exe" | Select-Object -First 1
if ($game) { $form.Icon = [Drawing.Icon]::ExtractAssociatedIcon($game.FullName) }
$form.ClientSize = New-Object Drawing.Size(960,540)
$form.MinimumSize = New-Object Drawing.Size(320,210)
$form.BackColor = [Drawing.Color]::FromArgb(16,21,26)
$form.StartPosition = 'CenterScreen'
$form.ShowInTaskbar = $true
$picture = New-Object Windows.Forms.PictureBox
$picture.Dock = 'Fill'
$picture.SizeMode = 'Zoom'
$form.Controls.Add($picture)
$waiting = New-Object Windows.Forms.Label
$waiting.Text = 'Waiting for live gameplay...'
$waiting.Dock = 'Fill'
$waiting.TextAlign = 'MiddleCenter'
$waiting.ForeColor = [Drawing.Color]::WhiteSmoke
$waiting.Font = New-Object Drawing.Font('Segoe UI',14)
$picture.Controls.Add($waiting)

# Publish demand only while restored. An expired request also covers viewer crashes.
$timer = New-Object Windows.Forms.Timer
$timer.Interval = 80
$script:last = 0
$script:next = 0
$timer.Add_Tick({
    if ($owner.HasExited) { $form.Close(); return }
    if ([Spectator.Window]::IsIconic($form.Handle)) {
        if ($script:next) { [IO.File]::Delete($request); $script:next = 0 }
        return
    }
    $now = [DateTime]::UtcNow.Ticks
    if ($now -ge $script:next) {
        [IO.File]::WriteAllText($request, '')
        $script:next = $now + 10000000
    }
    $stamp = [IO.File]::GetLastWriteTimeUtc($frame).Ticks
    if ($stamp -le $script:last -or ![IO.File]::Exists($frame)) { return }
    try { $bytes = [IO.File]::ReadAllBytes($frame) } catch [IO.IOException] { return }
    $stream = [IO.MemoryStream]::new($bytes)
    try {
        $image = [Drawing.Image]::FromStream($stream)
        $old = $picture.Image
        $picture.Image = [Drawing.Bitmap]::new($image)
        $image.Dispose()
        if ($old) { $old.Dispose() }
        $waiting.Visible = $false
        $script:last = $stamp
    } finally { $stream.Dispose() }
})
$form.Add_FormClosed({ [Windows.Forms.Application]::ExitThread() })
try {
    # Keep activation disabled during Show, then allow normal user Alt+Tab.
    $form.WindowState = 'Minimized'
    $style = [Spectator.Window]::GetWindowLong($form.Handle, -20)
    [void][Spectator.Window]::SetWindowLong($form.Handle, -20, $style -bor 0x08000000)
    $form.Show()
    [void][Spectator.Window]::SetWindowLong($form.Handle, -20, $style)
    Write-Output "viewer=$($form.Handle) minimized=$([Spectator.Window]::IsIconic($form.Handle)) foreground=$([Spectator.Window]::GetForegroundWindow() -eq $form.Handle)"
    $timer.Start()
    [Windows.Forms.Application]::Run()
} finally {
    $timer.Dispose()
    $form.Dispose()
    [IO.File]::Delete($request)
}
