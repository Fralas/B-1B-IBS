# Compila il modello di volo per DCS (Visual Studio Build Tools 2022).
param([string]$Uscita="$PSScriptRoot\..\mod\B-1B_IBS\bin")
$v='C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat'; $i='C:\Program Files\Eagle Dynamics\DCS World\API\include'
$t=if($env:B1FM_TEMP){$env:B1FM_TEMP}else{"$env:TEMP\b1fm"}; New-Item -ItemType Directory -Force $t,$Uscita | Out-Null
$r="cl /nologo /std:c++17 /utf-8 /EHsc /O2 /MT /W3 /LD /I`"$i`" `"$PSScriptRoot\dcs.cpp`" /Fo`"$t\\`" /Fe`"$Uscita\B1B_IBS_FM.dll`" /link /IMPLIB:`"$t\fm.lib`""
"@call `"$v`" >nul`r`n@$r`r`n" | Set-Content "$t\c.bat" -Encoding ascii; cmd /c "$t\c.bat"; if($LASTEXITCODE){exit 1}
