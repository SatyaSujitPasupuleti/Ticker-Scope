Add-Type -AssemblyName System.Drawing
Add-Type @'
using System;
using System.Runtime.InteropServices;
public class UI {
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr w,[Out] int[] rect);
 [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr w,[Out] int[] rect);
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")] public static extern IntPtr FindWindow(string cls,string title);
 [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr w,IntPtr after,int x,int y,int width,int height,uint flags);
 [DllImport("user32.dll")] public static extern IntPtr GetDC(IntPtr w);
 [DllImport("user32.dll")] public static extern int ReleaseDC(IntPtr w,IntPtr dc);
 [DllImport("gdi32.dll")] public static extern bool BitBlt(IntPtr target,int x,int y,int width,int height,IntPtr source,int sx,int sy,int rop);
 [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr w,uint msg,int wp,int lp);
}
'@
$env:TICKER_EVAL='30'
$p=Start-Process .\TickerBlood.exe -PassThru -RedirectStandardOutput run.log -RedirectStandardError err.log
Start-Sleep 12
Get-Content run.log,err.log
$w=[UI]::FindWindow('Static','Ticker Scope')
Write-Host $w; if ($w -eq [IntPtr]::Zero -or $p.HasExited) { throw "Missing window, exit $($p.ExitCode)" }
# Fit the 1024-wide hosted desktop at 90 percent scale.
$r=[int[]]::new(4)
$c=[int[]]::new(4)
[UI]::GetWindowRect($w,$r)
[UI]::GetClientRect($w,$c)
[UI]::SetCursorPos(1,1)
[UI]::SetWindowPos($w,[IntPtr](-1),8,8,936+$r[2]-$r[0]-$c[2],612+$r[3]-$r[1]-$c[3],0x40)
[UI]::GetClientRect($w,$c)
if ($c[2] -ne 936 -or $c[3] -ne 612) { throw "Unexpected client size $c" }
[UI]::PostMessage($w,15,0,0)
Start-Sleep 2
foreach ($name in 'line','candles') {
  Get-Content run.log
  $b=[Drawing.Bitmap]::new(936,612)
  $g=[Drawing.Graphics]::FromImage($b)
  $dc=$g.GetHdc()
  $source=[UI]::GetDC($w)
  if (![UI]::BitBlt($dc,0,0,936,612,$source,0,0,0xcc0020)) { throw 'Capture failed' }
  [UI]::ReleaseDC($w,$source)
  $g.ReleaseHdc($dc)
  $g.Dispose()
  $b.Save("$PWD\$name.png",[Drawing.Imaging.ImageFormat]::Png)
  $b.Dispose()
  [UI]::PostMessage($w,513,1,536*65536+810)
  [UI]::PostMessage($w,514,0,536*65536+810)
  Start-Sleep 2
}
Stop-Process -Id $p.Id
if ((Get-FileHash line.png).Hash -eq (Get-FileHash candles.png).Hash) { throw 'Chart did not change' }
