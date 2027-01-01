Add-Type -AssemblyName System.Drawing
Add-Type @'
using System;
using System.Runtime.InteropServices;
public class UI {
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
[UI]::SetWindowPos($w,[IntPtr](-1),0,0,0,0,0x43)
[UI]::PostMessage($w,15,0,0)
Start-Sleep 2
foreach ($name in 'line','candles') {
  Get-Content run.log
  $b=[Drawing.Bitmap]::new(1040,680)
  $g=[Drawing.Graphics]::FromImage($b)
  $dc=$g.GetHdc()
  $source=[UI]::GetDC($w)
  if (![UI]::BitBlt($dc,0,0,1040,680,$source,0,0,0xcc0020)) { throw 'Capture failed' }
  [UI]::ReleaseDC($w,$source)
  $g.ReleaseHdc($dc)
  $g.Dispose()
  $b.Save("$PWD\$name.png",[Drawing.Imaging.ImageFormat]::Png)
  $b.Dispose()
  [UI]::PostMessage($w,513,1,595*65536+900)
  [UI]::PostMessage($w,514,0,595*65536+900)
  Start-Sleep 2
}
Stop-Process -Id $p.Id
if ((Get-FileHash line.png).Hash -eq (Get-FileHash candles.png).Hash) { throw 'Chart did not change' }
