# Keeps Windows' own blur and rounded corners on the card windows.
#   -Root    folder of the card skins; every Rainmeter window whose .ini is under it gets the glass
#   -Corner  round (8 px) | small (4 px) | square
#   -Mode    blur | acrylic | off
#   -Detach  start the helper in the background and return at once (used by the skins)
# Only one helper runs per folder. It checks every 2 seconds and stops when Rainmeter closes.
# Rounded corners come from Windows 11 itself, so the blur is rounded too. On Windows 10 corners stay square.
param(
    [Parameter(Mandatory)][string]$Root,
    [ValidateSet('round', 'small', 'square')][string]$Corner = 'round',
    [ValidateSet('blur', 'acrylic', 'off')][string]$Mode = 'blur',
    [switch]$Detach
)

if ($Detach) {
    $argList = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$PSCommandPath`" -Root `"$Root`" -Corner $Corner -Mode $Mode"
    Start-Process powershell.exe -ArgumentList $argList -WindowStyle Hidden
    return
}

$key = [BitConverter]::ToString([Security.Cryptography.MD5]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($Root.ToLower()))).Replace('-', '')
$mutex = New-Object Threading.Mutex($false, "Local\RainmeterGlass_$key")
if (-not $mutex.WaitOne(0)) { return } # another helper already looks after these cards

Add-Type -TypeDefinition @'
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public static class SkinGlass
{
    [StructLayout(LayoutKind.Sequential)] struct AccentPolicy { public int State; public int Flags; public uint Color; public int Animation; }
    [StructLayout(LayoutKind.Sequential)] struct CompositionData { public int Attribute; public IntPtr Data; public int Size; }
    [StructLayout(LayoutKind.Sequential)] struct Rect { public int Left, Top, Right, Bottom; }
    delegate bool EnumProc(IntPtr hwnd, IntPtr lParam);

    [DllImport("user32.dll")] static extern int SetWindowCompositionAttribute(IntPtr hwnd, ref CompositionData data);
    [DllImport("user32.dll")] static extern int SetWindowRgn(IntPtr hwnd, IntPtr region, bool redraw);
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr hwnd, out Rect rect);
    [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc proc, IntPtr lParam);
    [DllImport("user32.dll")] static extern int GetWindowThreadProcessId(IntPtr hwnd, out int pid);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr hwnd, StringBuilder text, int max);
    [DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr hwnd, int attribute, ref int value, int size);
    [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr hwnd, int attribute, out int value, int size);

    const int DWMWA_WINDOW_CORNER_PREFERENCE = 33; // 1 square, 2 round, 3 small round
    const int WCA_ACCENT_POLICY = 19;              // accent state: 0 off, 3 blur, 4 acrylic

    static Dictionary<IntPtr, string> seen = new Dictionary<IntPtr, string>();

    public static int Check(int pid, string root, int corner, int state, bool force)
    {
        int fixedCount = 0;
        EnumWindows((hwnd, l) =>
        {
            int owner;
            GetWindowThreadProcessId(hwnd, out owner);
            if (owner != pid) return true;
            var text = new StringBuilder(1024);
            GetWindowText(hwnd, text, text.Capacity);
            if (!text.ToString().StartsWith(root, StringComparison.OrdinalIgnoreCase)) return true;

            Rect r;
            GetWindowRect(hwnd, out r);
            string size = (r.Right - r.Left) + "x" + (r.Bottom - r.Top);
            int current;
            bool cornerOk = DwmGetWindowAttribute(hwnd, DWMWA_WINDOW_CORNER_PREFERENCE, out current, 4) != 0 || current == corner;
            string last;
            bool known = seen.TryGetValue(hwnd, out last);
            if (!force && known && last == size && cornerOk) return true;

            if (!known) SetWindowRgn(hwnd, IntPtr.Zero, true); // drop any hand-made shape; Windows rounds the window itself

            int value = corner;
            DwmSetWindowAttribute(hwnd, DWMWA_WINDOW_CORNER_PREFERENCE, ref value, 4);

            var accent = new AccentPolicy { State = state, Flags = state == 4 ? 2 : 0, Color = 0x01FFFFFF };
            int bytes = Marshal.SizeOf(accent);
            IntPtr ptr = Marshal.AllocHGlobal(bytes);
            Marshal.StructureToPtr(accent, ptr, false);
            var data = new CompositionData { Attribute = WCA_ACCENT_POLICY, Data = ptr, Size = bytes };
            SetWindowCompositionAttribute(hwnd, ref data);
            Marshal.FreeHGlobal(ptr);

            seen[hwnd] = size;
            fixedCount++;
            return true;
        }, IntPtr.Zero);
        return fixedCount;
    }
}
'@

$cornerValue = @{ square = 1; round = 2; small = 3 }[$Corner]
$state = @{ off = 0; blur = 3; acrylic = 4 }[$Mode]
$tick = 0
while ($true) {
    $rm = Get-Process Rainmeter -ErrorAction SilentlyContinue
    if (-not $rm) { break }
    $force = ($tick % 15 -eq 0) # every 30 seconds re-apply everything, in case Windows dropped the blur
    foreach ($p in $rm) { [void][SkinGlass]::Check($p.Id, $Root, $cornerValue, $state, $force) }
    $tick++
    Start-Sleep -Seconds 2
}
$mutex.ReleaseMutex()
