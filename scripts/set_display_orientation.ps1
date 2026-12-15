param(
    [ValidateSet("Portrait", "Landscape")]
    [string]$Mode = "Portrait"
)

$code = @"
using System;
using System.Runtime.InteropServices;

[StructLayout(LayoutKind.Sequential, CharSet = CharSet.Ansi)]
public struct DEVMODE_ROTATE {
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmDeviceName;
    public short dmSpecVersion;
    public short dmDriverVersion;
    public short dmSize;
    public short dmDriverExtra;
    public int dmFields;
    public int dmPositionX;
    public int dmPositionY;
    public int dmDisplayOrientation;
    public int dmDisplayFixedOutput;
    public short dmColor;
    public short dmDuplex;
    public short dmYResolution;
    public short dmTTOption;
    public short dmCollate;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmFormName;
    public short dmLogPixels;
    public int dmBitsPerPel;
    public int dmPelsWidth;
    public int dmPelsHeight;
    public int dmDisplayFlags;
    public int dmDisplayFrequency;
    public int dmICMMethod;
    public int dmICMIntent;
    public int dmMediaType;
    public int dmDitherType;
    public int dmReserved1;
    public int dmReserved2;
    public int dmPanningWidth;
    public int dmPanningHeight;
}

public class DisplayRotator {
    [DllImport("user32.dll", CharSet = CharSet.Ansi)]
    public static extern int EnumDisplaySettings(string lpszDeviceName, int iModeNum, ref DEVMODE_ROTATE lpDevMode);

    [DllImport("user32.dll", CharSet = CharSet.Ansi)]
    public static extern int ChangeDisplaySettingsEx(string lpszDeviceName, ref DEVMODE_ROTATE lpDevMode, IntPtr hwnd, uint dwflags, IntPtr lParam);

    public static int SetMode(string dev, int width, int height, int hz, int orientation) {
        DEVMODE_ROTATE dm = new DEVMODE_ROTATE();
        dm.dmSize = (short)Marshal.SizeOf(typeof(DEVMODE_ROTATE));
        if (EnumDisplaySettings(dev, -1, ref dm) != 0) {
            dm.dmPelsWidth = width;
            dm.dmPelsHeight = height;
            dm.dmDisplayFrequency = hz;
            dm.dmDisplayOrientation = orientation;
            // DM_DISPLAYORIENTATION (0x80) | DM_PELSWIDTH (0x80000) | DM_PELSHEIGHT (0x100000) | DM_DISPLAYFREQUENCY (0x400000)
            dm.dmFields = 0x00000080 | 0x00080000 | 0x00100000 | 0x00400000;
            // CDS_UPDATEREGISTRY = 0x00000001
            return ChangeDisplaySettingsEx(dev, ref dm, IntPtr.Zero, 1, IntPtr.Zero);
        }
        return -99;
    }
}
"@

Add-Type -TypeDefinition $code -ErrorAction SilentlyContinue
Add-Type -AssemblyName System.Windows.Forms

$secondary = [System.Windows.Forms.Screen]::AllScreens | Where-Object { -not $_.Primary } | Select-Object -First 1
if (-not $secondary) {
    Write-Host "No secondary display found."
    exit 1
}

if ($Mode -eq "Portrait") {
    $res = [DisplayRotator]::SetMode($secondary.DeviceName, 1280, 1920, 60, 1)
    Write-Host "Switched $($secondary.DeviceName) to Portrait (1280x1920 @ 60Hz). Result code: $res"
} else {
    $res = [DisplayRotator]::SetMode($secondary.DeviceName, 1920, 1280, 60, 0)
    Write-Host "Switched $($secondary.DeviceName) to Landscape (1920x1280 @ 60Hz). Result code: $res"
}
