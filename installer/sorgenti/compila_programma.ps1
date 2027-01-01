# Compila il programma distribuito. Lo chiama costruisci.ps1
param([Parameter(Mandatory)][string]$Uscita,[Parameter(Mandatory)][string]$Indice,[Parameter(Mandatory)][string]$Versione,[Parameter(Mandatory)][string]$Icona,[Parameter(Mandatory)][string]$Crediti,[Parameter(Mandatory)][string]$Lavoro,[string]$Origine="")
[IO.File]::WriteAllText("$Lavoro\origine.txt",$Origine)
$n="$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319"; $v=@($Versione -split '[^0-9]+' | Where-Object { $_ }); while($v.Count -lt 4){$v+='0'}; $q=($v[0..3] -join '.')
@"
using System.Reflection;
[assembly: AssemblyTitle("B-1B Crew")][assembly: AssemblyProduct("B-1B Crew")][assembly: AssemblyDescription("Installer and crew link for an unofficial, fan-made DCS World mod")]
[assembly: AssemblyVersion("$q")][assembly: AssemblyFileVersion("$q")][assembly: AssemblyInformationalVersion("$Versione")][assembly: System.Runtime.Versioning.TargetFramework(".NETFramework,Version=v4.7.2")]
"@ | Out-File "$Lavoro\Dati.cs" -Encoding utf8
@'
<?xml version="1.0" encoding="utf-8"?>
<assembly manifestVersion="1.0" xmlns="urn:schemas-microsoft-com:asm.v1"><assemblyIdentity version="1.0.0.0" name="B1B.Crew"/>
<trustInfo xmlns="urn:schemas-microsoft-com:asm.v3"><security><requestedPrivileges><requestedExecutionLevel level="asInvoker" uiAccess="false"/></requestedPrivileges></security></trustInfo>
<compatibility xmlns="urn:schemas-microsoft-com:compatibility.v1"><application><supportedOS Id="{8e0f7a12-bfb3-4fe8-b9a5-48fd50a15a9a}"/></application></compatibility>
<application xmlns="urn:schemas-microsoft-com:asm.v3"><windowsSettings><dpiAware xmlns="http://schemas.microsoft.com/SMI/2005/WindowsSettings">true/pm</dpiAware><dpiAwareness xmlns="http://schemas.microsoft.com/SMI/2016/WindowsSettings">PerMonitorV2</dpiAwareness><longPathAware xmlns="http://schemas.microsoft.com/SMI/2016/WindowsSettings">true</longPathAware></windowsSettings></application></assembly>
'@ | Out-File "$Lavoro\app.manifest" -Encoding utf8
$f='Comune','Cifra','Codice','Router','Rete','Collegamento','Pacchetto','Scarico','Installatore','Carte','Testi','Finestra','Avvio' | ForEach-Object { "$PSScriptRoot\$_.cs" }
$a='/nologo','/unsafe','/optimize+','/debug-','/nowarn:0649','/target:winexe','/platform:x64',"/out:$Uscita","/win32icon:$Icona","/win32manifest:$Lavoro\app.manifest",'/r:System.Numerics.dll','/r:System.Security.dll','/r:System.IO.Compression.dll','/r:System.IO.Compression.FileSystem.dll','/r:Microsoft.CSharp.dll','/r:System.Core.dll','/r:System.Xml.dll','/r:System.Windows.Forms.dll','/r:System.Xaml.dll',"/r:$n\WPF\PresentationCore.dll","/r:$n\WPF\PresentationFramework.dll","/r:$n\WPF\WindowsBase.dll","/resource:$PSScriptRoot\Finestra.xaml,Finestra.xaml","/resource:$Crediti,CREDITI.txt","/resource:$Indice,indice.gz","/resource:$Lavoro\origine.txt,origine.txt"
& "$n\csc.exe" $a $f "$Lavoro\Dati.cs"; exit $LASTEXITCODE
