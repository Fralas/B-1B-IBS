<# Costruisce la versione da distribuire. Un comando solo:
     powershell -ExecutionPolicy Bypass -File costruisci.ps1
   -Versione 1.0   numero mostrato ai giocatori (se manca: quello di entry.lua)
   -GitHub proprietario/nome   il programma scarica i dati dalla versione v<Versione> di quel repository
   -Firma          firma il programma con firma.ps1 (serve il certificato, vedi FIRMA.md)
   -Veloce         compressione leggera, per le prove
   -SenzaDll       usa la B1B_IBS_FM.dll che c'e' nella mod invece di ricompilarla
   Risultato in uscita\. La mod non viene mai modificata. #>
param([string]$Mod="$PSScriptRoot\..\mod\B-1B_IBS",[string]$Sorgenti="$PSScriptRoot\..",[string]$Versione='',[string]$Uscita="$PSScriptRoot\uscita",[string]$Cache="$PSScriptRoot\cache",[string]$GitHub="",[switch]$Firma,[switch]$Veloce,[switch]$SenzaDll)
$ErrorActionPreference='Stop'; $t0=Get-Date; $Mod=(Resolve-Path $Mod).Path; function Passo($t){Write-Host "`n== $t" -ForegroundColor Yellow}; function Basta($t){Write-Host "FERMO: $t" -ForegroundColor Red; exit 1}
[Diagnostics.Process]::GetCurrentProcess().PriorityClass='BelowNormal'
if(!$Versione){$Versione=[regex]::Match([IO.File]::ReadAllText("$Mod\entry.lua"),'version\s*=\s*"([^"]+)"').Groups[1].Value}; if($Versione -notmatch '^[0-9][0-9A-Za-z.\-]*$'){Basta "versione non valida: '$Versione'"}
$origine=""; if($GitHub){if($GitHub -notmatch '^[A-Za-z0-9-]+/[A-Za-z0-9._-]+$'){Basta "repository non valido: $GitHub"}; $origine="https://github.com/$GitHub/releases/download/v$Versione"}
$serve=9GB; if(!(Test-Path $Cache)){$serve+=2GB}; $lib=(New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($PSScriptRoot))).AvailableFreeSpace; if($lib -lt $serve){Basta "servono $([int]($serve/1GB)) GB liberi, ce ne sono $([int]($lib/1GB))"}
$lav=Join-Path ([IO.Path]::GetTempPath()) "b1b_costruisci_$PID"; New-Item -ItemType Directory -Force $lav,$Cache,$Uscita | Out-Null
try{
Passo 'Strumento di costruzione'; & powershell -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\sorgenti\compila_strumento.ps1" -Finestra -Uscita "$lav\s"; if($LASTEXITCODE){Basta 'compilazione'}; $st="$lav\s\strumento.exe"
Passo 'Prove di cifratura e codici'; & $st cifra; if($LASTEXITCODE){Basta 'cifratura'}
Passo 'Fotografia della mod'; $foto="$lav\mod"      # si lavora su una copia ferma: la mod puo' essere rigenerata nel frattempo
function Elenco{(Get-ChildItem $Mod -Recurse -File | ForEach-Object { "$($_.FullName)|$($_.Length)|$($_.LastWriteTimeUtc.Ticks)" }) -join "`n"}
for($k=0;;$k++){$prima=Elenco; robocopy $Mod $foto /MIR /XD "$Mod\Cockpit\Scripts\avio\mappe" /NJH /NJS /NDL /NP /NFL /R:2 /W:2 | Out-Null; if($LASTEXITCODE -lt 8 -and (Elenco) -eq $prima){break}; if($k -ge 3){Basta 'la mod sta cambiando: riprovare quando e'' ferma'}; Write-Host 'la mod e'' cambiata, rifaccio la copia'; Start-Sleep 20}; Write-Host 'ok      copia ferma'; $no=@([IO.File]::ReadAllLines("$PSScriptRoot\esclusi.txt") | ForEach-Object { ($_ -split '#')[0].Trim() } | Where-Object { $_ }); $via=0; Get-ChildItem $foto -Recurse -File | ForEach-Object { $n=$_.FullName.Substring($foto.Length+1).Replace('\','/'); if($no | Where-Object { $n -like $_ }){Remove-Item $_.FullName; $via++} }; Write-Host "ok      tolti dalla copia $via file esclusi"
if(!$SenzaDll){Passo 'Libreria di volo, versione da distribuire'; $env:B1FM_TEMP="$lav\fm"; & powershell -NoProfile -ExecutionPolicy Bypass -File "$Sorgenti\fm\compila.ps1" -Uscita "$foto\bin"; $env:B1FM_TEMP=$null; if($LASTEXITCODE){Basta 'compilazione della libreria di volo'}; Write-Host 'ok      compilata dai sorgenti nella copia, senza registro di prova'}
Passo 'Controllo della mod'; & $st verifica $foto $Sorgenti --intera $Mod; if($LASTEXITCODE){Basta 'la mod non e'' pronta: vedi le righe GUASTO'}
Passo "Pacchetto, versione $Versione"; Get-ChildItem $Uscita -File | Where-Object { $_.Name -match '^(B-1B_IBS\.data\d+|B-1B_Setup\.exe|SHA256SUMS\.txt|SUPERATO_NON_PUBBLICARE\.txt|README\.txt|LEGGIMI\.txt|CREDITS\.txt|relay\.py)$' } | Remove-Item
$a=@('impacchetta',$foto,$Uscita,$Cache,'--esclusi',"$PSScriptRoot\esclusi.txt",'--indice',"$lav\indice.gz",'--versione',$Versione); if($Veloce){$a+='--veloce'}; & $st $a; if($LASTEXITCODE){Basta 'pacchetto'}
Get-ChildItem $Uscita -Filter 'B-1B_IBS.data*' | Where-Object { $_.Length -ge 2GB } | ForEach-Object { Basta "$($_.Name) supera 2 GB: GitHub non lo accetta" }
Passo 'Programma'; & $st foto "$lav\foto" | Out-Null; $exe="$Uscita\B-1B_Setup.exe"
& powershell -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\sorgenti\compila_programma.ps1" -Uscita $exe -Indice "$lav\indice.gz" -Versione $Versione -Icona "$lav\foto\icona.ico" -Crediti "$foto\CREDITI.txt" -Lavoro $lav -Origine $origine; if($LASTEXITCODE){Basta 'compilazione del programma'}
if($Firma){Passo 'Firma'; & "$PSScriptRoot\firma.ps1" -File $exe; if(!$?){Basta 'firma non riuscita'}}
Copy-Item "$PSScriptRoot\README.txt" "$Uscita\README.txt"; Copy-Item "$foto\CREDITI.txt" "$Uscita\CREDITS.txt"; Copy-Item "$PSScriptRoot\relay\relay.py" "$Uscita\relay.py"
Passo 'Ricerca di dati personali nei file finali'; $spie=@($env:USERNAME,$env:COMPUTERNAME,'\Users\','/Users/','\AppData\','scratch-20') | Where-Object { $_.Length -gt 3 }; $l1=[Text.Encoding]::GetEncoding(28591); $male=0
$gz=New-Object IO.Compression.GZipStream([IO.File]::OpenRead("$lav\indice.gz")),([IO.Compression.CompressionMode]::Decompress); $r=New-Object IO.StreamReader($gz); $testi=@{'indice'=$r.ReadToEnd()}; $r.Close()
Get-ChildItem $Uscita -File | Where-Object { $_.Name -notlike '*.data*' } | ForEach-Object { $x=$l1.GetString([IO.File]::ReadAllBytes($_.FullName)); $testi[$_.Name]=$x+"`n"+$x.Replace("`0",'') }
foreach($k in $testi.Keys){foreach($s in $spie){if($testi[$k].IndexOf($s,[StringComparison]::OrdinalIgnoreCase) -ge 0){$male++; Write-Host "GUASTO  $k contiene un dato personale o un percorso ($(if($s -in $env:USERNAME,$env:COMPUTERNAME){'nome'}else{$s}))"}}}; if($male){Basta 'dati personali nei file finali'}; Write-Host "ok      $($testi.Count) file (il contenuto dei .data e' gia' stato controllato prima di comprimere)"
Passo 'Impronte SHA-256'; $righe=Get-ChildItem $Uscita -File | Where-Object { $_.Name -ne 'SHA256SUMS.txt' } | Sort-Object Name | ForEach-Object { (Get-FileHash $_.FullName -Algorithm SHA256).Hash.ToLower()+'  '+$_.Name }; [IO.File]::WriteAllText("$Uscita\SHA256SUMS.txt",($righe -join "`n")+"`n"); $righe
$fir=(Get-AuthenticodeSignature $exe).Status; Write-Host "`nPRONTO in $Uscita, $([int]((Get-Date)-$t0).TotalSeconds) s. Firma: $fir" -ForegroundColor Green
}finally{Remove-Item $lav -Recurse -Force -ErrorAction SilentlyContinue}
