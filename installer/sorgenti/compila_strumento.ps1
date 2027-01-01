# compila lo strumento da riga di comando (costruzione e collaudi). -Finestra aggiunge l'interfaccia, per fotografarla
param([string]$Uscita="$PSScriptRoot\..\strumento",[switch]$Finestra)
$n="$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319"; New-Item -ItemType Directory -Force $Uscita | Out-Null
$f='Comune','Cifra','Codice','Router','Rete','Collegamento','Pacchetto','Scarico','Installatore','Carte','Strumento'; $a=@('/nologo','/unsafe','/optimize+','/debug-','/target:exe',"/out:$Uscita\strumento.exe",'/r:System.Numerics.dll','/r:System.Security.dll','/r:System.IO.Compression.dll','/r:System.IO.Compression.FileSystem.dll','/r:Microsoft.CSharp.dll','/r:System.Core.dll','/r:System.Xml.dll')
if($Finestra){$f+='Testi','Finestra'; $a+='/define:FINESTRA','/r:System.Xaml.dll',"/r:$n\WPF\PresentationCore.dll","/r:$n\WPF\PresentationFramework.dll","/r:$n\WPF\WindowsBase.dll","/resource:$PSScriptRoot\Finestra.xaml,Finestra.xaml","/resource:$PSScriptRoot\..\..\mod\sorgenti\CREDITS.txt,CREDITS.txt"}
& "$n\csc.exe" $a ($f | ForEach-Object { "$PSScriptRoot\$_.cs" }); exit $LASTEXITCODE
