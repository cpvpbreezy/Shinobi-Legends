param([string]$action, [int]$x=0, [int]$y=0, [string]$out="$env:TEMP\claude\s.png")
Add-Type @'
using System;using System.Runtime.InteropServices;
public class U{[DllImport("user32.dll")]public static extern bool SetCursorPos(int x,int y);[DllImport("user32.dll")]public static extern void mouse_event(int f,int x,int y,int d,int e);
[DllImport("user32.dll")]public static extern bool SetForegroundWindow(IntPtr h);[DllImport("user32.dll")]public static extern bool ShowWindow(IntPtr h,int c);[DllImport("user32.dll")]public static extern void keybd_event(byte k,byte s,int f,int e);}
'@
$p = Get-Process RobloxStudioBeta | ?{ $_.MainWindowTitle -like '*Shinobi*' } | select -First 1
[U]::keybd_event(0x12,0,0,0); [U]::SetForegroundWindow($p.MainWindowHandle) | Out-Null; [U]::keybd_event(0x12,0,2,0)
Start-Sleep -m 400
if ($action -eq 'click') { [U]::SetCursorPos($x,$y); Start-Sleep -m 150; [U]::mouse_event(2,0,0,0,0); Start-Sleep -m 60; [U]::mouse_event(4,0,0,0,0); Start-Sleep 2 }
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds; $bmp=New-Object Drawing.Bitmap $b.Width,$b.Height
[Drawing.Graphics]::FromImage($bmp).CopyFromScreen(0,0,0,0,$b.Size); $bmp.Save($out)
