$display=$args[0]
$rotation=$args[1]

$assemblies=(
	"System",
	"System.Windows.Forms"
)

# Build the base source code
$source=@"
using System;
using System.Linq;
using System.Runtime.InteropServices;
using System.Windows.Forms;
namespace RotateDisplayPowerShell
{
    public static class RotateDisplay
    {
        public static void Main(string[] args)
        {
			
			uint[] splitArgs = args[0].Split(',').Select(n => Convert.ToUInt32(n)).ToArray();
			
			
			uint deviceID   = 0;			// if no args: 0 = DISPLAY1, 1 = DISPLAY2 etc
			uint rotateMode = 0;			// if no args: 0 = default, 1 = 90deg, 2 = 180deg, 3 = 270deg
			
			if(splitArgs != null && splitArgs.Length == 2)
			{
				deviceID   = splitArgs[0];
				rotateMode = splitArgs[1];
			}

            DISPLAY_DEVICE d = new DISPLAY_DEVICE();
            DEVMODE dm = new DEVMODE();
            d.cb = Marshal.SizeOf(d);

            NativeMethods.EnumDisplayDevices(null, deviceID, ref d, 0);

            if (0 != NativeMethods.EnumDisplaySettings(
                d.DeviceName, NativeMethods.ENUM_CURRENT_SETTINGS, ref dm))
            {
                int temp = dm.dmPelsHeight;
                dm.dmPelsHeight = dm.dmPelsWidth;
                dm.dmPelsWidth = temp;



                switch (rotateMode)
                {
                    case 270:
                        dm.dmDisplayOrientation = NativeMethods.DMDO_270;
                        break;
                    case 180:
                        dm.dmDisplayOrientation = NativeMethods.DMDO_180;
                        break;
                    case 90:
                        dm.dmDisplayOrientation = NativeMethods.DMDO_90;
                        break;
                    case 0:
                        dm.dmDisplayOrientation = NativeMethods.DMDO_DEFAULT;
                        break;
                    default:
                        break;
                }

                DISP_CHANGE iRet = NativeMethods.ChangeDisplaySettingsEx(
                    d.DeviceName, ref dm, IntPtr.Zero,
                    DisplaySettingsFlags.CDS_UPDATEREGISTRY, IntPtr.Zero);
                // if (iRet != DISP_CHANGE.Successful) handle error
            }
        }
        
        public static uint GetDisplayFromPoint(int x, int y)
        {
            // Enumerate all displays to find which one contains the point
            uint deviceIndex = 0;
            while (true)
            {
                DISPLAY_DEVICE d = new DISPLAY_DEVICE();
                d.cb = Marshal.SizeOf(d);
                
                if (!NativeMethods.EnumDisplayDevices(null, deviceIndex, ref d, 0))
                    break;
                    
                DEVMODE dm = new DEVMODE();
                if (NativeMethods.EnumDisplaySettings(d.DeviceName, NativeMethods.ENUM_CURRENT_SETTINGS, ref dm) != 0)
                {
                    // Check if this monitor contains the point
                    // dmPosition is a POINTL struct with x and y fields
                    long posX = dm.dmPosition.x;
                    long posY = dm.dmPosition.y;
                    
                    if (x >= posX && x < posX + dm.dmPelsWidth && y >= posY && y < posY + dm.dmPelsHeight)
                    {
                        return deviceIndex;
                    }
                }
                
                deviceIndex++;
            }
            
            return 0; // Default to first display
        }
        
        public static void RotateDisplayByDeviceID(uint deviceID, uint rotateMode)
        {
            DISPLAY_DEVICE d = new DISPLAY_DEVICE();
            DEVMODE dm = new DEVMODE();
            d.cb = Marshal.SizeOf(d);

            NativeMethods.EnumDisplayDevices(null, deviceID, ref d, 0);

            if (0 != NativeMethods.EnumDisplaySettings(
                d.DeviceName, NativeMethods.ENUM_CURRENT_SETTINGS, ref dm))
            {
                int temp = dm.dmPelsHeight;
                dm.dmPelsHeight = dm.dmPelsWidth;
                dm.dmPelsWidth = temp;

                switch (rotateMode)
                {
                    case 270:
                        dm.dmDisplayOrientation = NativeMethods.DMDO_270;
                        break;
                    case 180:
                        dm.dmDisplayOrientation = NativeMethods.DMDO_180;
                        break;
                    case 90:
                        dm.dmDisplayOrientation = NativeMethods.DMDO_90;
                        break;
                    case 0:
                        dm.dmDisplayOrientation = NativeMethods.DMDO_DEFAULT;
                        break;
                    default:
                        break;
                }

                NativeMethods.ChangeDisplaySettingsEx(
                    d.DeviceName, ref dm, IntPtr.Zero,
                    DisplaySettingsFlags.CDS_UPDATEREGISTRY, IntPtr.Zero);
            }
        }
    }

    internal class NativeMethods
    {
        [DllImport("user32.dll")]
        internal static extern DISP_CHANGE ChangeDisplaySettingsEx(
            string lpszDeviceName, ref DEVMODE lpDevMode, IntPtr hwnd,
            DisplaySettingsFlags dwflags, IntPtr lParam);

        [DllImport("user32.dll")]
        internal static extern bool EnumDisplayDevices(
            string lpDevice, uint iDevNum, ref DISPLAY_DEVICE lpDisplayDevice,
            uint dwFlags);

        [DllImport("user32.dll", CharSet = CharSet.Ansi)]
        internal static extern int EnumDisplaySettings(
            string lpszDeviceName, int iModeNum, ref DEVMODE lpDevMode);

        [DllImport("user32.dll")]
        internal static extern IntPtr MonitorFromPoint(POINT pt, uint dwFlags);

        [DllImport("user32.dll")]
        internal static extern bool GetCursorPos(out POINT lpPoint);

        [DllImport("user32.dll")]
        internal static extern bool RegisterHotKey(IntPtr hWnd, int id, uint fsModifiers, uint vk);

        [DllImport("user32.dll")]
        internal static extern bool UnregisterHotKey(IntPtr hWnd, int id);

        [DllImport("user32.dll")]
        internal static extern IntPtr SetWindowsHookEx(int idHook, LowLevelMouseProc lpfn, IntPtr hMod, uint dwThreadId);

        [DllImport("user32.dll")]
        internal static extern bool UnhookWindowsHookEx(IntPtr hhk);

        [DllImport("user32.dll")]
        internal static extern IntPtr CallNextHookEx(IntPtr hhk, int nCode, IntPtr wParam, IntPtr lParam);

        [DllImport("kernel32.dll")]
        internal static extern IntPtr GetModuleHandle(string lpModuleName);

        public const int DMDO_DEFAULT = 0;
        public const int DMDO_90 = 3;
        public const int DMDO_180 = 2;
        public const int DMDO_270 = 1;

        public const int ENUM_CURRENT_SETTINGS = -1;
        public const uint MONITOR_DEFAULTTONEAREST = 2;
        
        public const int WH_MOUSE_LL = 14;
        public const int WM_LBUTTONDOWN = 0x0201;
        public const int WM_RBUTTONDOWN = 0x0204;
        
        public const uint MOD_CONTROL = 0x0002;
        public const uint MOD_ALT = 0x0001;
        public const uint VK_UP = 0x26;
        public const uint VK_DOWN = 0x28;
        public const uint VK_LEFT = 0x25;
        public const uint VK_RIGHT = 0x27;
        public const uint WM_HOTKEY = 0x0312;
    }
    
    internal delegate IntPtr LowLevelMouseProc(int nCode, IntPtr wParam, IntPtr lParam);
    
    [StructLayout(LayoutKind.Sequential)]
    internal struct POINT
    {
        public int X;
        public int Y;
    }
    
    [StructLayout(LayoutKind.Sequential)]
    internal struct RECT
    {
        public int Left;
        public int Top;
        public int Right;
        public int Bottom;
    }
    
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Auto)]
    internal struct MONITORINFOEX
    {
        public int Size;
        public RECT Monitor;
        public RECT WorkArea;
        public uint Flags;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)]
        public string DeviceName;
    }

    [StructLayout(LayoutKind.Explicit, CharSet = CharSet.Ansi)]
    internal struct DEVMODE
    {
        public const int CCHDEVICENAME = 32;
        public const int CCHFORMNAME = 32;

        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = CCHDEVICENAME)]
        [System.Runtime.InteropServices.FieldOffset(0)]
        public string dmDeviceName;
        [System.Runtime.InteropServices.FieldOffset(32)]
        public Int16 dmSpecVersion;
        [System.Runtime.InteropServices.FieldOffset(34)]
        public Int16 dmDriverVersion;
        [System.Runtime.InteropServices.FieldOffset(36)]
        public Int16 dmSize;
        [System.Runtime.InteropServices.FieldOffset(38)]
        public Int16 dmDriverExtra;
        [System.Runtime.InteropServices.FieldOffset(40)]
        public DM dmFields;

        [System.Runtime.InteropServices.FieldOffset(44)]
        Int16 dmOrientation;
        [System.Runtime.InteropServices.FieldOffset(46)]
        Int16 dmPaperSize;
        [System.Runtime.InteropServices.FieldOffset(48)]
        Int16 dmPaperLength;
        [System.Runtime.InteropServices.FieldOffset(50)]
        Int16 dmPaperWidth;
        [System.Runtime.InteropServices.FieldOffset(52)]
        Int16 dmScale;
        [System.Runtime.InteropServices.FieldOffset(54)]
        Int16 dmCopies;
        [System.Runtime.InteropServices.FieldOffset(56)]
        Int16 dmDefaultSource;
        [System.Runtime.InteropServices.FieldOffset(58)]
        Int16 dmPrintQuality;

        [System.Runtime.InteropServices.FieldOffset(44)]
        public POINTL dmPosition;
        [System.Runtime.InteropServices.FieldOffset(52)]
        public Int32 dmDisplayOrientation;
        [System.Runtime.InteropServices.FieldOffset(56)]
        public Int32 dmDisplayFixedOutput;

        [System.Runtime.InteropServices.FieldOffset(60)]
        public short dmColor;
        [System.Runtime.InteropServices.FieldOffset(62)]
        public short dmDuplex;
        [System.Runtime.InteropServices.FieldOffset(64)]
        public short dmYResolution;
        [System.Runtime.InteropServices.FieldOffset(66)]
        public short dmTTOption;
        [System.Runtime.InteropServices.FieldOffset(68)]
        public short dmCollate;
        [System.Runtime.InteropServices.FieldOffset(72)]
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = CCHFORMNAME)]
        public string dmFormName;
        [System.Runtime.InteropServices.FieldOffset(102)]
        public Int16 dmLogPixels;
        [System.Runtime.InteropServices.FieldOffset(104)]
        public Int32 dmBitsPerPel;
        [System.Runtime.InteropServices.FieldOffset(108)]
        public Int32 dmPelsWidth;
        [System.Runtime.InteropServices.FieldOffset(112)]
        public Int32 dmPelsHeight;
        [System.Runtime.InteropServices.FieldOffset(116)]
        public Int32 dmDisplayFlags;
        [System.Runtime.InteropServices.FieldOffset(116)]
        public Int32 dmNup;
        [System.Runtime.InteropServices.FieldOffset(120)]
        public Int32 dmDisplayFrequency;
    }

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Ansi)]
    internal struct DISPLAY_DEVICE
    {
        [MarshalAs(UnmanagedType.U4)]
        public int cb;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)]
        public string DeviceName;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)]
        public string DeviceString;
        [MarshalAs(UnmanagedType.U4)]
        public DisplayDeviceStateFlags StateFlags;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)]
        public string DeviceID;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)]
        public string DeviceKey;
    }

    [StructLayout(LayoutKind.Sequential)]
    struct POINTL
    {
        public long x;
        public long y;
    }

    enum DISP_CHANGE : int
    {
        Successful = 0,
        Restart = 1,
        Failed = -1,
        BadMode = -2,
        NotUpdated = -3,
        BadFlags = -4,
        BadParam = -5,
        BadDualView = -6
    }

    [Flags()]
    enum DisplayDeviceStateFlags : int
    {
        AttachedToDesktop = 0x1,
        MultiDriver = 0x2,

        PrimaryDevice = 0x4,

        MirroringDriver = 0x8,

        VGACompatible = 0x16,

        Removable = 0x20,

        ModesPruned = 0x8000000,
        Remote = 0x4000000,
        Disconnect = 0x2000000
    }

    [Flags()]
    enum DisplaySettingsFlags : int
    {
        CDS_UPDATEREGISTRY = 1,
        CDS_TEST = 2,
        CDS_FULLSCREEN = 4,
        CDS_GLOBAL = 8,
        CDS_SET_PRIMARY = 0x10,
        CDS_RESET = 0x40000000,
        CDS_NORESET = 0x10000000
    }

    [Flags()]
    enum DM : int
    {
        Orientation = 0x1,
        PaperSize = 0x2,
        PaperLength = 0x4,
        PaperWidth = 0x8,
        Scale = 0x10,
        Position = 0x20,
        NUP = 0x40,
        DisplayOrientation = 0x80,
        Copies = 0x100,
        DefaultSource = 0x200,
        PrintQuality = 0x400,
        Color = 0x800,
        Duplex = 0x1000,
        YResolution = 0x2000,
        TTOption = 0x4000,
        Collate = 0x8000,
        FormName = 0x10000,
        LogPixels = 0x20000,
        BitsPerPixel = 0x40000,
        PelsWidth = 0x80000,
        PelsHeight = 0x100000,
        DisplayFlags = 0x200000,
        DisplayFrequency = 0x400000,
        ICMMethod = 0x800000,
        ICMIntent = 0x1000000,
        MediaType = 0x2000000,
        DitherType = 0x4000000,
        PanningWidth = 0x8000000,
        PanningHeight = 0x10000000,
        DisplayFixedOutput = 0x20000000
    }
}
"@
try {
	Add-Type -ReferencedAssemblies $assemblies -TypeDefinition $source -Language CSharp -ErrorAction Stop
} catch {
	# Type might already exist from previous run, ignore if it's just that error
	if ($_.Exception.Message -notlike "*already exists*") {
		throw
	}
}

#arg0 : 0 = DISPLAY1, 1 = DISPLAY2 etc
#arg1 : 0|90|180|270 screen rotation clockwise

# If arguments provided, use original command-line mode
if ($args.count -eq 2)
{
	[RotateDisplayPowerShell.RotateDisplay]::Main("$display,$rotation")
}
elseif ($args.count -eq 0)
{
	# Interactive mode: Click on a screen, then use Ctrl+Shift+Alt+Arrow keys to rotate
	# Combine both source definitions so HotkeyHandler can access RotateDisplay
	# Remove the closing namespace brace from source, then add HotkeyHandler before closing namespace
	
	# Remove the @"@ terminator and the closing namespace brace
	$sourceContent = $source -replace '@"$', ''  # Remove @"@ terminator
	$sourceContent = $sourceContent -replace '\}\s*$', ''  # Remove closing namespace brace
	$combinedSource = $sourceContent + @"
	
	public class HotkeyHandler : Form
	{
		private const int WM_HOTKEY = 0x0312;
		private const int WM_LBUTTONDOWN = 0x0201;
		private const uint MOD_CONTROL = 0x0002;
		private const uint MOD_ALT = 0x0001;
		private const uint MOD_SHIFT = 0x0004;
		private const uint VK_UP = 0x26;
		private const uint VK_DOWN = 0x28;
		private const uint VK_LEFT = 0x25;
		private const uint VK_RIGHT = 0x27;
		private const uint VK_ESCAPE = 0x1B;
		private const int WH_MOUSE_LL = 14;
		private const int WM_CLOSE = 0x0010;
		
		private uint selectedDisplay = 0;
		private bool displaySelected = false;
		private IntPtr mouseHook = IntPtr.Zero;
		private LowLevelMouseProc mouseProc;
		
		[DllImport("user32.dll")]
		private static extern bool RegisterHotKey(IntPtr hWnd, int id, uint fsModifiers, uint vk);
		
		[DllImport("user32.dll")]
		private static extern bool UnregisterHotKey(IntPtr hWnd, int id);
		
		[DllImport("user32.dll")]
		private static extern bool GetCursorPos(out POINT lpPoint);
		
		[DllImport("user32.dll")]
		private static extern IntPtr SetWindowsHookEx(int idHook, LowLevelMouseProc lpfn, IntPtr hMod, uint dwThreadId);
		
		[DllImport("user32.dll")]
		private static extern bool UnhookWindowsHookEx(IntPtr hhk);
		
		[DllImport("user32.dll")]
		private static extern IntPtr CallNextHookEx(IntPtr hhk, int nCode, IntPtr wParam, IntPtr lParam);
		
		[DllImport("kernel32.dll")]
		private static extern IntPtr GetModuleHandle(string lpModuleName);
		
		[DllImport("kernel32.dll")]
		private static extern bool SetConsoleCtrlHandler(ConsoleCtrlDelegate HandlerRoutine, bool Add);
		
		private delegate bool ConsoleCtrlDelegate(int CtrlType);
		
		private static HotkeyHandler instance;
		private static bool ConsoleCtrlHandler(int ctrlType)
		{
			if (instance != null)
			{
				instance.Invoke(new Action(() => {
					instance.Close();
				}));
			}
			return true;
		}
		
		[StructLayout(LayoutKind.Sequential)]
		private struct POINT
		{
			public int X;
			public int Y;
		}
		
		[StructLayout(LayoutKind.Sequential)]
		private struct MSLLHOOKSTRUCT
		{
			public POINT pt;
			public uint mouseData;
			public uint flags;
			public uint time;
			public IntPtr dwExtraInfo;
		}
		
		private delegate IntPtr LowLevelMouseProc(int nCode, IntPtr wParam, IntPtr lParam);
		
		public HotkeyHandler()
		{
			instance = this;
			this.WindowState = FormWindowState.Minimized;
			this.ShowInTaskbar = false;
			this.FormBorderStyle = FormBorderStyle.FixedToolWindow;
			this.Load += HotkeyHandler_Load;
			
			// Set up console control handler for Ctrl+C
			SetConsoleCtrlHandler(ConsoleCtrlHandler, true);
			
			// Set up low-level mouse hook
			mouseProc = MouseHookProc;
			IntPtr hMod = GetModuleHandle(null);
			mouseHook = SetWindowsHookEx(WH_MOUSE_LL, mouseProc, hMod, 0);
		}
		
		private void HotkeyHandler_Load(object sender, EventArgs e)
		{
			// Register hotkeys after form is loaded and handle is available
			RegisterHotKey(this.Handle, 1, MOD_CONTROL | MOD_SHIFT | MOD_ALT, VK_UP);
			RegisterHotKey(this.Handle, 2, MOD_CONTROL | MOD_SHIFT | MOD_ALT, VK_DOWN);
			RegisterHotKey(this.Handle, 3, MOD_CONTROL | MOD_SHIFT | MOD_ALT, VK_LEFT);
			RegisterHotKey(this.Handle, 4, MOD_CONTROL | MOD_SHIFT | MOD_ALT, VK_RIGHT);
			RegisterHotKey(this.Handle, 5, MOD_CONTROL | MOD_SHIFT | MOD_ALT, VK_ESCAPE); // Exit hotkey
		}
		
		private IntPtr MouseHookProc(int nCode, IntPtr wParam, IntPtr lParam)
		{
			if (nCode >= 0 && wParam.ToInt32() == WM_LBUTTONDOWN)
			{
				MSLLHOOKSTRUCT hookStruct = (MSLLHOOKSTRUCT)Marshal.PtrToStructure(lParam, typeof(MSLLHOOKSTRUCT));
				uint display = RotateDisplayPowerShell.RotateDisplay.GetDisplayFromPoint(hookStruct.pt.X, hookStruct.pt.Y);
				selectedDisplay = display;
				displaySelected = true;
			}
			return CallNextHookEx(mouseHook, nCode, wParam, lParam);
		}
		
		protected override void WndProc(ref Message m)
		{
			if (m.Msg == WM_HOTKEY)
			{
				int hotkeyId = m.WParam.ToInt32();
				
				// Exit hotkey (Ctrl+Shift+Alt+Escape)
				if (hotkeyId == 5)
				{
					this.Close();
					return;
				}
				
				if (!displaySelected)
				{
					return;
				}
				
				uint rotation = 0;
				switch (hotkeyId)
				{
					case 1: // Up arrow - 0 degrees (landscape)
						rotation = 0;
						break;
					case 2: // Down arrow - 180 degrees (landscape inverted)
						rotation = 180;
						break;
					case 3: // Left arrow - 270 degrees (portrait)
						rotation = 270;
						break;
					case 4: // Right arrow - 90 degrees (portrait inverted)
						rotation = 90;
						break;
				}
				
				RotateDisplayPowerShell.RotateDisplay.RotateDisplayByDeviceID(selectedDisplay, rotation);
			}
			
			base.WndProc(ref m);
		}
		
		protected override void Dispose(bool disposing)
		{
			if (disposing)
			{
				if (mouseHook != IntPtr.Zero)
				{
					UnhookWindowsHookEx(mouseHook);
				}
				UnregisterHotKey(this.Handle, 1);
				UnregisterHotKey(this.Handle, 2);
				UnregisterHotKey(this.Handle, 3);
				UnregisterHotKey(this.Handle, 4);
				UnregisterHotKey(this.Handle, 5);
			}
			base.Dispose(disposing);
		}
	}
}
"@
	
	try {
		Add-Type -ReferencedAssemblies $assemblies -TypeDefinition $combinedSource -Language CSharp -ErrorAction Stop
	} catch {
		# Type might already exist from previous run, ignore if it's just that error
		if ($_.Exception.Message -notlike "*already exists*") {
			throw
		}
	}
	
	Write-Host "Interactive mode: Click on any display, then press Ctrl+Shift+Alt+Arrow keys to rotate."
	Write-Host "Arrow keys: Up=0°, Right=90°, Down=180°, Left=270°"
	Write-Host "Press Ctrl+Shift+Alt+Escape to exit (or Ctrl+C in PowerShell)."
	
	$form = New-Object RotateDisplayPowerShell.HotkeyHandler
	
	# Handle form closing to ensure cleanup
	$form.Add_FormClosing({
		[System.Windows.Forms.Application]::Exit()
	})
	
	try {
		[System.Windows.Forms.Application]::Run($form)
	} finally {
		# Ensure cleanup - check if form is not already disposed
		if ($null -ne $form -and !$form.IsDisposed) {
			$form.Dispose()
		}
	}
}
else 
{ 
	# Reset all displays to default landscape mode
	[RotateDisplayPowerShell.RotateDisplay]::Main("0,0")
	[RotateDisplayPowerShell.RotateDisplay]::Main("1,0")
	[RotateDisplayPowerShell.RotateDisplay]::Main("2,0")
	[RotateDisplayPowerShell.RotateDisplay]::Main("3,0")
	[RotateDisplayPowerShell.RotateDisplay]::Main("4,0")
	[RotateDisplayPowerShell.RotateDisplay]::Main("5,0")
	[RotateDisplayPowerShell.RotateDisplay]::Main("6,0")	
	[RotateDisplayPowerShell.RotateDisplay]::Main("7,0")	
	[RotateDisplayPowerShell.RotateDisplay]::Main("8,0")	
	[RotateDisplayPowerShell.RotateDisplay]::Main("9,0")	
}
