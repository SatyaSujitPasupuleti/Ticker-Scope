Add-Type -AssemblyName System.Drawing
Add-Type @'
using System;
using System.Runtime.InteropServices;
public class UI {
 [DllImport("user32.dll")] public static extern IntPtr FindWindow(string cls,string title);
 [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr w,IntPtr dc,uint flags);
 [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr w,uint msg,int wp,int lp);
}
'@
$env:TICKER_EVAL='30'
$p=Start-Process .\TickerBlood.exe -PassThru -RedirectStandardOutput run.log -RedirectStandardError err.log
Start-Sleep 12
Get-Content run.log,err.log
$w=[UI]::FindWindow($null,'Ticker Scope')
if (!$w -or $p.HasExited) { throw "Missing window, exit $($p.ExitCode)" }
foreach ($name in 'line','candles') {
  $b=[Drawing.Bitmap]::new(1040,680)
  $g=[Drawing.Graphics]::FromImage($b)
  $dc=$g.GetHdc()
  [UI]::PrintWindow($w,$dc,3)
  $g.ReleaseHdc($dc)
  $g.Dispose()
  $b.Save("$PWD\$name.png",[Drawing.Imaging.ImageFormat]::Png)
  $b.Dispose()
  [UI]::PostMessage($w,513,1,595*65536+900)
  [UI]::PostMessage($w,514,0,595*65536+900)
  Start-Sleep 2
}
Stop-Process -Id $p.Id
