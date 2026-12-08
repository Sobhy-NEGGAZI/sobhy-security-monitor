@echo off
rem ============================================================================
rem  SOBHY SECURITY MONITOR  v2.1
rem  Auteur   : Sobhy NEGGAZI
rem  Copyright (c) 2026 Sobhy NEGGAZI - Licence MIT (voir LICENSE)
rem  Cible    : Windows 11 Pro (CMD + Windows PowerShell 5.1 integre)
rem  Usage    : SobhySecurityMonitor.bat [/noadmin] [/report] [/?]
rem  Nature   : outil de consultation, ne modifie aucun reglage de securite
rem  Codes    : 0 = succes, 1 = erreur
rem ============================================================================
setlocal EnableExtensions DisableDelayedExpansion

set "APP=SOBHY SECURITY MONITOR"
set "VER=2.1"
set "SELF=%~f0"
set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"

if "%~1"=="/?" goto USAGE
if not exist "%PS%" goto NO_PS

rem --- Droits administrateur (demande UAC, sinon mode limite) -----------------
set "ADMIN=0"
fltmc >nul 2>&1 && set "ADMIN=1"
if "%ADMIN%"=="1" goto INIT
if /i "%~1"=="/noadmin" goto INIT
if /i "%~1"=="/report" goto INIT
echo Demande des droits administrateur...
"%PS%" -NoProfile -Command "try { Start-Process -FilePath $env:SELF -Verb RunAs -ErrorAction Stop } catch { exit 1 }"
if errorlevel 1 goto INIT
exit /b 0

:INIT
cd /d "%~dp0" 2>nul
set "LOGDIR=%~dp0SecurityMonitor_Logs"
if not exist "%LOGDIR%\" md "%LOGDIR%" 2>nul
if not exist "%LOGDIR%\" set "LOGDIR=%LOCALAPPDATA%\SobhySecurityMonitor"
if not exist "%LOGDIR%\" md "%LOGDIR%" 2>nul
set "ALERTLOG=%LOGDIR%\Security_Alerts.log"

if /i "%~1"=="/report" (
    call :ENGINE REPORT
    goto END
)

title %APP% v%VER% - Sobhy NEGGAZI
mode con: cols=100 lines=40 >nul 2>&1
"%PS%" -NoProfile -Command "try { $b = $Host.UI.RawUI.BufferSize; $b.Height = 3000; $Host.UI.RawUI.BufferSize = $b } catch {}"

rem --- Couleurs ANSI ----------------------------------------------------------
for /f %%a in ('echo prompt $E^| cmd') do set "ESC=%%a"
set "R=%ESC%[0m"
set "CY=%ESC%[96m"
set "WH=%ESC%[97m"
set "GR=%ESC%[92m"
set "YE=%ESC%[93m"
set "RE=%ESC%[91m"
set "DG=%ESC%[90m"
set "HD=%ESC%[97;44m"

if "%ADMIN%"=="1" (set "MODE=%GR%ADMINISTRATEUR") else (set "MODE=%YE%LIMITE - certaines donnees seront masquees")

:MENU
cls
call :BANNER
echo    %DG%Poste :%R% %COMPUTERNAME%    %DG%Utilisateur :%R% %USERNAME%    %DG%Mode :%R% %MODE%%R%
echo.
echo    %CY%--- SURVEILLANCE -----------------------------------------------------------------%R%
echo      %YE%[1]%R%  Connexions reseau actives          %DG%processus, adresses, signature%R%
echo      %YE%[2]%R%  Ports en ecoute                    %DG%services exposes%R%
echo      %YE%[3]%R%  Peripheriques USB et smartphones   %DG%presents et historique%R%
echo      %YE%[4]%R%  Surveillance en temps reel         %DG%alertes toutes les 10 s%R%
echo.
echo    %CY%--- AUDIT ------------------------------------------------------------------------%R%
echo      %YE%[5]%R%  Etat de la protection              %DG%antivirus, pare-feu, acces distant%R%
echo      %YE%[6]%R%  Journal de securite Windows        %DG%connexions et echecs%R%
echo      %YE%[7]%R%  Comptes, partages et demarrage     %DG%persistance%R%
echo.
echo    %CY%--- RAPPORTS ---------------------------------------------------------------------%R%
echo      %YE%[8]%R%  Generer le rapport complet HTML
echo      %YE%[9]%R%  Historique des alertes
echo      %YE%[D]%R%  Ouvrir le dossier des journaux
echo.
echo      %RE%[0]%R%  Quitter
echo.
echo    %DG%----------------------------------------------------------------------------------%R%
choice /c 123456789D0 /n /m "   Votre choix : "
set "SEL=%errorlevel%"

if "%SEL%"=="11" goto QUIT
if "%SEL%"=="10" (
    start "" "%LOGDIR%"
    goto MENU
)
if "%SEL%"=="1" call :SCREEN NETWORK  "CONNEXIONS RESEAU ACTIVES"
if "%SEL%"=="2" call :SCREEN PORTS    "PORTS EN ECOUTE"
if "%SEL%"=="3" call :SCREEN USB      "PERIPHERIQUES USB ET SMARTPHONES"
if "%SEL%"=="4" call :SCREEN MONITOR  "SURVEILLANCE EN TEMPS REEL"
if "%SEL%"=="5" call :SCREEN STATUS   "ETAT DE LA PROTECTION"
if "%SEL%"=="6" call :SCREEN EVENTS   "JOURNAL DE SECURITE WINDOWS"
if "%SEL%"=="7" call :SCREEN ACCOUNTS "COMPTES, PARTAGES ET DEMARRAGE"
if "%SEL%"=="8" call :SCREEN REPORT   "RAPPORT COMPLET"
if "%SEL%"=="9" call :SCREEN HISTORY  "HISTORIQUE DES ALERTES"
goto MENU

rem === Sous-programmes ========================================================
:BANNER
echo.
echo    %CY%==================================================================================%R%
echo    %HD%                                                                                  %R%
echo    %HD%                    S O B H Y    S E C U R I T Y    M O N I T O R                 %R%
echo    %HD%                       Windows 11 Pro  -  v%VER%  -  Sobhy NEGGAZI                    %R%
echo    %HD%                                                                                  %R%
echo    %CY%==================================================================================%R%
exit /b 0

:SCREEN
cls
echo.
echo    %HD%  %~2  %R%
echo    %DG%----------------------------------------------------------------------------------%R%
call :ENGINE %1
if errorlevel 1 echo    %RE%[ERREUR] L'operation n'a pas abouti.%R%
echo.
echo    %DG%----------------------------------------------------------------------------------%R%
echo    Appuyez sur une touche pour revenir au menu...
pause >nul
exit /b 0

:ENGINE
set "ACTION=%~1"
"%PS%" -NoProfile -Command "$s = Get-Content -LiteralPath $env:SELF -Raw; & ([scriptblock]::Create($s.Substring($s.LastIndexOf('#PSENGINE'))))"
exit /b %errorlevel%

:USAGE
echo %APP% v%VER%
echo.
echo   SobhySecurityMonitor.bat             Menu interactif (demande l'elevation)
echo   SobhySecurityMonitor.bat /noadmin    Menu sans elevation
echo   SobhySecurityMonitor.bat /report     Genere le rapport HTML puis quitte
echo   SobhySecurityMonitor.bat /?          Affiche cette aide
exit /b 0

:NO_PS
echo [ERREUR] Windows PowerShell est introuvable sur ce poste.
pause
exit /b 1

:QUIT
cls
call :BANNER
echo.
echo    %GR%Session terminee.%R% Journaux : %LOGDIR%
echo.
timeout /t 2 >nul

:END
endlocal & exit /b %errorlevel%

#PSENGINE
# --- Moteur de collecte (execute par :ENGINE, jamais par CMD) -----------------
$ErrorActionPreference = 'SilentlyContinue'
$ProgressPreference = 'SilentlyContinue'
$isAdmin = $env:ADMIN -eq '1'
$procCache = @{}
$sigCache = @{}

function Title($t) { Write-Host ""; Write-Host "  >> $t" -ForegroundColor Cyan }
function Show($data) {
    if ($data) { $data | Format-Table -AutoSize -Wrap | Out-String -Width 96 | Write-Host }
    else { Write-Host "     Aucune donnee (ou droits insuffisants)." -ForegroundColor DarkGray }
}
function Log($msg) {
    Add-Content -LiteralPath $env:ALERTLOG -Value ("[{0}] {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $msg) -Encoding UTF8
}

function Get-Proc($id) {
    $k = [int]$id
    if (-not $procCache.ContainsKey($k)) { $procCache[$k] = Get-Process -Id $k }
    $procCache[$k]
}
function Get-Sig($path) {
    if (-not $path) { return 'Inconnue' }
    if (-not $sigCache.ContainsKey($path)) {
        $s = Get-AuthenticodeSignature -LiteralPath $path
        $sigCache[$path] = if ($s.Status -eq 'Valid') { 'Valide' } else { 'A VERIFIER' }
    }
    $sigCache[$path]
}

function Get-Connections {
    Get-NetTCPConnection -State Established |
        Where-Object { $_.RemoteAddress -notmatch '^(127\.|::1$)' } |
        ForEach-Object {
            $p = Get-Proc $_.OwningProcess
            [pscustomobject]@{
                Processus = $p.ProcessName
                PID       = $_.OwningProcess
                Distant   = "$($_.RemoteAddress):$($_.RemotePort)"
                Signature = Get-Sig $p.Path
            }
        } | Sort-Object Processus, Distant
}

function Get-Ports {
    $risk = @{ 21='FTP'; 23='Telnet'; 135='RPC'; 139='NetBIOS'; 445='SMB'; 3389='Bureau a distance'; 5900='VNC'; 5985='WinRM HTTP'; 5986='WinRM HTTPS' }
    Get-NetTCPConnection -State Listen | ForEach-Object {
        [pscustomobject]@{
            Port      = $_.LocalPort
            Adresse   = $_.LocalAddress
            Processus = (Get-Proc $_.OwningProcess).ProcessName
            Portee    = if ($_.LocalAddress -match '^(127\.|::1$)') { 'Locale' } else { 'Reseau' }
            Remarque  = $risk[[int]$_.LocalPort]
        }
    } | Sort-Object Port, Adresse
}

function Get-Usb {
    Get-PnpDevice -PresentOnly |
        Where-Object { $_.InstanceId -like 'USB*' -or $_.Class -eq 'WPD' } |
        Select-Object @{n='Nom';e={$_.FriendlyName}}, @{n='Classe';e={$_.Class}}, @{n='Etat';e={$_.Status}}, InstanceId
}
function Get-UsbHistory {
    Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Enum\USBSTOR\*\*' |
        Select-Object @{n='Stockage';e={$_.FriendlyName}}, @{n='Identifiant';e={$_.PSChildName}}
}

function Check($name, $ok, $detail) {
    $state = 'ATTENTION'
    if ($null -eq $ok) { $state = 'INCONNU' } elseif ($ok) { $state = 'OK' }
    [pscustomobject]@{ Etat = $state; Controle = $name; Detail = $detail }
}
function Get-Status {
    $mp = Get-MpComputerStatus
    if ($mp) {
        Check 'Protection en temps reel Defender' $mp.RealTimeProtectionEnabled "Mode : $($mp.AMRunningMode)"
        Check 'Signatures antivirus (3 jours max)' ($mp.AntivirusSignatureAge -le 3) "Age : $($mp.AntivirusSignatureAge) jour(s)"
    } else { Check 'Microsoft Defender' $null 'Non disponible (autre antivirus ?)' }

    $fw = Get-NetFirewallProfile -PolicyStore ActiveStore
    if ($fw) { foreach ($f in $fw) { Check "Pare-feu : profil $($f.Name)" ("$($f.Enabled)" -eq 'True') "Actif : $($f.Enabled)" } }
    else { Check 'Pare-feu' $null 'Lecture impossible' }

    $rdp = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server').fDenyTSConnections
    if ($null -ne $rdp) { Check 'Bureau a distance desactive' ($rdp -eq 1) "fDenyTSConnections = $rdp" }

    $wr = Get-Service WinRM
    if ($wr) { Check 'Gestion a distance WinRM arretee' ($wr.Status -ne 'Running') "Service : $($wr.Status)" }

    $uac = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System').EnableLUA
    Check 'Controle de compte utilisateur (UAC)' ($uac -eq 1) "EnableLUA = $uac"

    $smb = Get-SmbServerConfiguration
    if ($smb) { Check 'Protocole SMBv1 desactive' (-not $smb.EnableSMB1Protocol) "SMB1 : $($smb.EnableSMB1Protocol)" }
    else { Check 'Protocole SMBv1' $null 'Droits administrateur requis' }

    $bl = Get-BitLockerVolume -MountPoint $env:SystemDrive
    if ($bl) { Check 'Chiffrement BitLocker du disque systeme' ("$($bl.ProtectionStatus)" -eq 'On') "Protection : $($bl.ProtectionStatus)" }
    else { Check 'Chiffrement BitLocker' $null 'Droits administrateur requis' }
}

function Get-Events {
    if (-not $isAdmin) { return }
    $labels = @{ 4624='Ouverture de session'; 4625='ECHEC de connexion'; 4648='Identifiants explicites'; 4720='Compte cree'; 4732='Ajout a un groupe'; 5140='Acces a un partage'; 1102='Journal efface' }
    Get-WinEvent -FilterHashtable @{ LogName='Security'; Id=[int[]]$labels.Keys; StartTime=(Get-Date).AddDays(-7) } -MaxEvents 1500 |
        ForEach-Object {
            $d = @{}
            foreach ($n in ([xml]$_.ToXml()).Event.EventData.Data) { $d[$n.Name] = $n.'#text' }
            # Les ouvertures de session des services Windows sont ignorees
            if ($_.Id -eq 4624 -and (@('2','3','7','10','11') -notcontains $d.LogonType -or $d.TargetUserName -match '\$$|^(SYSTEM|DWM-|UMFD-|ANONYMOUS)')) { return }
            $user = $d.TargetUserName
            if (-not $user) { $user = $d.SubjectUserName }
            [pscustomobject]@{
                Date      = $_.TimeCreated.ToString('dd/MM HH:mm:ss')
                ID        = $_.Id
                Evenement = $labels[$_.Id]
                Compte    = $user
                Source    = $d.IpAddress
            }
        } | Select-Object -First 40
}

function Get-Admins {
    Get-LocalGroupMember -SID 'S-1-5-32-544' | Select-Object @{n='Administrateur';e={$_.Name}}, @{n='Type';e={$_.ObjectClass}}
}
function Get-Users {
    Get-LocalUser | Select-Object @{n='Compte';e={$_.Name}}, @{n='Actif';e={$_.Enabled}}, @{n='Derniere connexion';e={$_.LastLogon}}
}
function Get-Shares { Get-SmbShare | Select-Object Name, Path, Description }
function Get-Startup { Get-CimInstance Win32_StartupCommand | Select-Object Name, Command, User }

function Start-Monitor {
    function Snapshot {
        $h = @{}
        foreach ($c in Get-Connections) { $h["RESEAU  $($c.Processus) -> $($c.Distant) [signature : $($c.Signature)]"] = 1 }
        foreach ($p in Get-Ports | Where-Object Portee -eq 'Reseau') { $h["PORT    $($p.Port) ouvert par $($p.Processus)"] = 1 }
        foreach ($u in Get-Usb) { $h["USB     $($u.Nom) ($($u.InstanceId))"] = 1 }
        $h
    }
    Write-Host "  Creation de la reference initiale..." -ForegroundColor DarkGray
    $old = Snapshot
    Log 'Surveillance demarree'
    Write-Host "  Surveillance active. Appuyez sur Q pour arreter." -ForegroundColor Green
    while ($true) {
        for ($i = 0; $i -lt 100; $i++) {
            if ([Console]::KeyAvailable -and [Console]::ReadKey($true).Key -eq 'Q') { Log 'Surveillance arretee'; return }
            Start-Sleep -Milliseconds 100
        }
        $procCache.Clear()
        $new = Snapshot
        $changes = @()
        $changes += $new.Keys | Where-Object { -not $old.ContainsKey($_) } | ForEach-Object { "+ $_" }
        $changes += $old.Keys | Where-Object { -not $new.ContainsKey($_) } | ForEach-Object { "- $_" }
        foreach ($c in $changes) {
            $color = 'Gray'
            if ($c -match '^\+ (USB|PORT)') { $color = 'Yellow' }
            if ($c -match 'A VERIFIER') { $color = 'Red' }
            Write-Host ("  {0}  {1}" -f (Get-Date -Format 'HH:mm:ss'), $c) -ForegroundColor $color
            Log $c
        }
        $old = $new
    }
}

function New-Report {
    $file = Join-Path $env:LOGDIR ("Rapport_{0}_{1}.html" -f $env:COMPUTERNAME, (Get-Date -Format 'yyyyMMdd_HHmmss'))
    $sections = [ordered]@{
        'Etat de la protection'    = { Get-Status }
        'Connexions actives'       = { Get-Connections }
        'Ports en ecoute'          = { Get-Ports }
        'Peripheriques USB'        = { Get-Usb }
        'Historique stockage USB'  = { Get-UsbHistory }
        'Journal de securite (7 jours)' = { Get-Events }
        'Administrateurs'          = { Get-Admins }
        'Comptes locaux'           = { Get-Users }
        'Partages'                 = { Get-Shares }
        'Programmes au demarrage'  = { Get-Startup }
    }
    $body = "<h1>Sobhy Security Monitor</h1><p>Poste : $env:COMPUTERNAME | Date : $(Get-Date -Format 'dd/MM/yyyy HH:mm') | Administrateur : $isAdmin</p>"
    foreach ($name in $sections.Keys) {
        Write-Host "  Analyse : $name" -ForegroundColor DarkGray
        $data = & $sections[$name]
        $body += "<h2>$name</h2>"
        if ($data) { $body += ($data | ConvertTo-Html -Fragment | Out-String) }
        else { $body += '<p>Aucune donnee (ou droits insuffisants).</p>' }
    }
    $css = '<meta charset="utf-8"><title>Rapport de securite</title><style>body{font-family:Segoe UI,sans-serif;margin:32px;color:#1b1f24}h1{background:#0b3d91;color:#fff;padding:16px}h2{color:#0b3d91;border-bottom:2px solid #0b3d91;margin-top:32px}table{border-collapse:collapse;width:100%;font-size:13px}th,td{border:1px solid #d0d7de;padding:6px 8px;text-align:left;word-break:break-all}th{background:#eef2f8}</style>'
    ConvertTo-Html -Head $css -Body $body | Set-Content -LiteralPath $file -Encoding UTF8
    if (Test-Path -LiteralPath $file) {
        Write-Host "  [OK] Rapport : $file" -ForegroundColor Green
        Invoke-Item -LiteralPath $file
    } else { exit 1 }
}

if (-not $isAdmin -and @('EVENTS','REPORT','STATUS','USB') -contains $env:ACTION) {
    Write-Host "  [!] Mode limite : relancez en administrateur pour un resultat complet." -ForegroundColor Yellow
}

$errLog = Join-Path $env:LOGDIR 'Erreurs.log'
$Error.Clear()
trap {
    Write-Host "  [ERREUR] $($_.Exception.Message)" -ForegroundColor Red
    Add-Content -LiteralPath $errLog -Value "$(Get-Date -Format s) [$env:ACTION] $($_.Exception.Message) | $($_.InvocationInfo.PositionMessage)"
    exit 1
}

switch ($env:ACTION) {
    'NETWORK'  { Show (Get-Connections); Write-Host "  'A VERIFIER' signale une signature non validee, pas forcement une menace." -ForegroundColor DarkGray }
    'PORTS'    { Show (Get-Ports); Write-Host "  Un port en ecoute n'est pas la preuve d'une intrusion." -ForegroundColor DarkGray }
    'USB'      { Title 'Presents'; Show (Get-Usb | Select-Object Nom, Classe, Etat); Title 'Historique du stockage USB'; Show (Get-UsbHistory) }
    'STATUS'   {
        foreach ($c in Get-Status) {
            $color = @{ 'OK'='Green'; 'ATTENTION'='Yellow'; 'INCONNU'='DarkGray' }[$c.Etat]
            Write-Host ("  [{0,-9}] {1,-42} {2}" -f $c.Etat, $c.Controle, $c.Detail) -ForegroundColor $color
        }
    }
    'EVENTS'   { Show (Get-Events) }
    'ACCOUNTS' { Title 'Administrateurs'; Show (Get-Admins); Title 'Comptes locaux'; Show (Get-Users); Title 'Partages'; Show (Get-Shares); Title 'Demarrage'; Show (Get-Startup) }
    'MONITOR'  { Start-Monitor }
    'REPORT'   { New-Report }
    'HISTORY'  {
        if (Test-Path -LiteralPath $env:ALERTLOG) { Get-Content -LiteralPath $env:ALERTLOG -Tail 200 }
        else { Write-Host "  Aucune alerte enregistree." }
        Write-Host "`n  Fichier : $env:ALERTLOG" -ForegroundColor DarkGray
    }
}
foreach ($e in $Error) {
    Add-Content -LiteralPath $errLog -Value "$(Get-Date -Format s) [$env:ACTION] $($e.Exception.Message)"
}
exit 0
