# Inicio rapido: prepara Java, ejecuta las pruebas Karate y abre el reporte.
# Uso: .\start.ps1 [-Tags "<expresion>"] [-Env dev|qa] [-Headless] [-Paralelo|-Secuencial] [-Hilos N]
#                  [-SinPreguntas] [-NoOpen] [-Help]
# Tambien acepta la forma --tags, --env, --headless, --paralelo, --secuencial, --hilos, --sin-preguntas, -y,
# --no-open, --help (la usa start.bat).
param(
    [string]$Tags = '',
    [string]$Env = 'dev',
    [switch]$Headless,
    [Alias('Parallel')][switch]$Paralelo,
    [switch]$Secuencial,
    [Alias('Threads')][string]$Hilos = '',
    [Alias('Yes')][switch]$SinPreguntas,
    [switch]$NoOpen,
    [switch]$Help,
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$Rest
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$Project = 'choucair-api-karate'
$Version = '1.5.0'

if ($null -ne (Get-Variable -Name IsWindows -ErrorAction SilentlyContinue)) {
    $OnWindows = [bool]$IsWindows
} else {
    $OnWindows = $true
}

# Locale UTF-8 (Linux/macOS): con un locale POSIX/C, Gradle falla al borrar reportes con tildes.
if (-not $OnWindows) {
    $loc = $env:LC_ALL
    if (-not $loc) { $loc = $env:LC_CTYPE }
    if (-not $loc) { $loc = $env:LANG }
    if ("$loc" -notmatch '(?i)utf-?8') {
        if ($IsMacOS) { $env:LC_ALL = 'en_US.UTF-8' } else { $env:LC_ALL = 'C.UTF-8' }
    }
}
$OnMac = $false
if ($null -ne (Get-Variable -Name IsMacOS -ErrorAction SilentlyContinue)) {
    $OnMac = [bool]$IsMacOS
}

function Show-Usage {
    @"
$Project $Version - Inicio rapido (Karate + Gradle)

Uso: .\start.ps1 [opciones]   (o start.bat)

Opciones:
  -Tags "<expresion>"   Filtra por tags de Karate (ej. -Tags "@smoke" o "@post,@put").
  -Env dev|qa           Ambiente de ejecucion (por defecto: dev).
  -Headless             No aplica en este proyecto (API): se acepta y se ignora con aviso.
  -Paralelo             Ejecuta los escenarios en paralelo (por defecto 4 hilos). Alias: -Parallel.
  -Secuencial           Ejecuta con un solo hilo (-Dkarate.threads=1).
  -Hilos N              Numero de hilos (1 a 16). Con N=1 equivale a -Secuencial. Alias: -Threads.
  -SinPreguntas         No hace preguntas interactivas; usa los valores por defecto (paralelo con 4 hilos). Alias: -Yes.
  -NoOpen               No abrir el reporte al terminar.
  -Help                 Muestra esta ayuda.

Tambien se aceptan --tags, --env, --headless, --paralelo (--parallel), --secuencial, --hilos N (--threads N),
--sin-preguntas (-y, --yes), --no-open y --help.
Si la sesion es interactiva y no se indica -SinPreguntas, pregunta si se ejecuta en paralelo y con cuantos hilos
(cada pregunta se omite si ya se indico su opcion).
Requiere solo Git. Si no hay Amazon Corretto 21+ (el que exige el toolchain de Gradle) se descarga Amazon Corretto 21 a
%USERPROFILE%\.choucair\jdk\corretto-21 (sin permisos de administrador).
El codigo de salida es el de Gradle.
"@
}

# Forma --opcion (para start.bat y paridad con start.sh)
$i = 0
$list = @()
if ($Rest) { $list = @($Rest) }
while ($i -lt $list.Count) {
    $a = $list[$i]
    switch -Regex ($a) {
        '^--tags$' {
            if ($i + 1 -ge $list.Count) { [Console]::Error.WriteLine('Error: --tags requiere un valor.'); exit 2 }
            $Tags = $list[$i + 1]; $i += 2; continue
        }
        '^--tags=' { $Tags = $a.Substring(7); $i += 1; continue }
        '^--env$' {
            if ($i + 1 -ge $list.Count) { [Console]::Error.WriteLine('Error: --env requiere dev o qa.'); exit 2 }
            $Env = $list[$i + 1]; $i += 2; continue
        }
        '^--env=' { $Env = $a.Substring(6); $i += 1; continue }
        '^--headless$' { $Headless = [switch]$true; $i += 1; continue }
        '^(--paralelo|--parallel)$' { $Paralelo = [switch]$true; $i += 1; continue }
        '^--secuencial$' { $Secuencial = [switch]$true; $i += 1; continue }
        '^(--hilos|--threads)$' {
            if ($i + 1 -ge $list.Count) { [Console]::Error.WriteLine("Error: $a requiere un numero entre 1 y 16."); exit 2 }
            $Hilos = $list[$i + 1]; $i += 2; continue
        }
        '^(--hilos|--threads)=' { $Hilos = $a.Substring($a.IndexOf('=') + 1); $i += 1; continue }
        '^(--sin-preguntas|-y|--yes)$' { $SinPreguntas = [switch]$true; $i += 1; continue }
        '^--no-open$' { $NoOpen = [switch]$true; $i += 1; continue }
        '^(--help|-h|/\?)$' { $Help = [switch]$true; $i += 1; continue }
        default {
            [Console]::Error.WriteLine("Error: opcion desconocida '$a'.")
            [Console]::Error.WriteLine((Show-Usage | Out-String))
            exit 2
        }
    }
}

if ($Help) { Show-Usage; exit 0 }

if ($Env -ne 'dev' -and $Env -ne 'qa') {
    [Console]::Error.WriteLine("Error: --env debe ser dev o qa (recibido '$Env').")
    exit 2
}
if ($Headless) {
    Write-Host 'Aviso: --headless no aplica en este proyecto (pruebas de API); se ignora.'
}

# ---- Paralelo e hilos ---------------------------------------------------
$HilosDefecto = 4
function Test-Hilos([string]$Valor) {
    if ($Valor -notmatch '^\d{1,2}$') { return $false }
    $n = [int]$Valor
    return ($n -ge 1 -and $n -le 16)
}

$HilosIndicados = ($Hilos -ne '')
if ($HilosIndicados -and -not (Test-Hilos $Hilos)) {
    [Console]::Error.WriteLine("Error: --hilos debe ser un entero entre 1 y 16 (recibido '$Hilos').")
    exit 2
}
$ParaleloDecidido = $false
$EsParalelo = $true
if ($Secuencial) {
    $ParaleloDecidido = $true; $EsParalelo = $false
    if ($HilosIndicados -and [int]$Hilos -gt 1) {
        Write-Host "Aviso: --secuencial prevalece sobre --hilos $Hilos; se usa 1 hilo."
    }
    $Hilos = '1'; $HilosIndicados = $true
} elseif ($Paralelo) {
    $ParaleloDecidido = $true
} elseif ($HilosIndicados) {
    $ParaleloDecidido = $true
    if ([int]$Hilos -le 1) { $EsParalelo = $false }
}

$Interactivo = $false
if ((-not $SinPreguntas) -and ($Host.Name -eq 'ConsoleHost') -and `
    (-not [Console]::IsInputRedirected) -and (-not [Console]::IsOutputRedirected)) {
    $Interactivo = $true
}

function Read-SiNo([string]$Texto, [bool]$Defecto) {
    while ($true) {
        $resp = (Read-Host $Texto)
        if ($null -eq $resp) { $resp = '' }
        $resp = $resp.Trim().ToLowerInvariant()
        if ($resp -eq '') { return $Defecto }
        if ($resp -in @('s', 'si', 'sí', 'y', 'yes')) { return $true }
        if ($resp -in @('n', 'no')) { return $false }
        Write-Host 'Respuesta no valida: escribe s o n.'
    }
}

if ($Interactivo -and -not $ParaleloDecidido) {
    $EsParalelo = Read-SiNo '¿Ejecutar en paralelo? [S/n]' $true
}
if ($EsParalelo) {
    if (-not $HilosIndicados -and $Interactivo) {
        while ($true) {
            $resp = (Read-Host "¿Cuántos hilos? [$HilosDefecto]")
            if ($null -eq $resp) { $resp = '' }
            $resp = $resp.Trim()
            if ($resp -eq '') { $resp = "$HilosDefecto" }
            if (Test-Hilos $resp) { $Hilos = $resp; $HilosIndicados = $true; break }
            Write-Host 'Valor no valido: escribe un entero entre 1 y 16.'
        }
    }
    if (-not $HilosIndicados) { $Hilos = "$HilosDefecto" }
    if ([int]$Hilos -le 1) { $EsParalelo = $false; $Hilos = '1' }
} else {
    $Hilos = '1'
}
$HilosNum = [int]$Hilos
if ($EsParalelo) {
    Write-Host "Configuración: headless=No, paralelo=Sí ($HilosNum hilos)"
} else {
    Write-Host 'Configuración: headless=No, paralelo=No'
}

if ($PSVersionTable.PSVersion.Major -lt 6) {
    [Net.ServicePointManager]::SecurityProtocol = 'Tls12'
}

$Root = $PSScriptRoot
Set-Location -LiteralPath $Root

Write-Host '=============================================='
Write-Host " $Project v$Version"
Write-Host '=============================================='

# ---- Java -------------------------------------------------------------
function Get-JavaMajor([string]$JavaExe) {
    if (-not (Test-Path -LiteralPath $JavaExe)) { return 0 }
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $out = & $JavaExe -version 2>&1 | ForEach-Object { "$_" }
    } catch {
        return 0
    } finally {
        $ErrorActionPreference = $prev
    }
    $first = ($out | Where-Object { $_ -match ' version "' } | Select-Object -First 1)
    if (-not ($out | Where-Object { $_ -match 'Corretto' })) { return 0 }
    if ($first -match '"(\d+)(\.(\d+))?') {
        $maj = [int]$Matches[1]
        if ($maj -eq 1 -and $Matches[3]) { $maj = [int]$Matches[3] }
        return $maj
    }
    return 0
}

$JavaName = 'java'
if ($OnWindows) { $JavaName = 'java.exe' }

$UserHome = $env:USERPROFILE
if (-not $UserHome) { $UserHome = $env:HOME }
$CacheDir = Join-Path (Join-Path (Join-Path $UserHome '.choucair') 'jdk') 'corretto-21'

$JavaFound = $false
if ($env:JAVA_HOME -and ((Get-JavaMajor (Join-Path (Join-Path $env:JAVA_HOME 'bin') $JavaName)) -ge 21)) {
    Write-Host "[Java] Usando JAVA_HOME: $env:JAVA_HOME"
    $JavaFound = $true
} else {
    $cmd = Get-Command $JavaName -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd -and ((Get-JavaMajor $cmd.Source) -ge 21)) {
        Write-Host "[Java] Usando java del PATH: $($cmd.Source)"
        $JavaFound = $true
    }
}

if (-not $JavaFound) {
    $CacheJava = Join-Path (Join-Path $CacheDir 'bin') $JavaName
    if ((Get-JavaMajor $CacheJava) -ge 21) {
        Write-Host "[Java] Usando cache: $CacheDir"
    } else {
        Write-Host '[Java] No se encontro Amazon Corretto 21+. Descargando Amazon Corretto 21 (una sola vez)...'
        $arch = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()
        if ($arch -eq 'Arm64') { $carch = 'aarch64' } elseif ($arch -eq 'X64') { $carch = 'x64' } else {
            [Console]::Error.WriteLine("Error: arquitectura no soportada ($arch).")
            exit 1
        }
        if ($OnWindows) {
            if ($carch -ne 'x64') { [Console]::Error.WriteLine('Error: solo se soporta Windows x64.'); exit 1 }
            $url = 'https://corretto.aws/downloads/latest/amazon-corretto-21-x64-windows-jdk.zip'
            $ext = 'zip'
        } else {
            if ($OnMac) { $plat = 'macos' } else { $plat = 'linux' }
            $url = "https://corretto.aws/downloads/latest/amazon-corretto-21-$carch-$plat-jdk.tar.gz"
            $ext = 'tar.gz'
        }
        $parent = Split-Path -Parent $CacheDir
        New-Item -ItemType Directory -Force -Path $parent | Out-Null
        $tmp = Join-Path $parent ('tmp.' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
        New-Item -ItemType Directory -Force -Path $tmp | Out-Null
        try {
            $archive = Join-Path $tmp "jdk.$ext"
            $dest = Join-Path $tmp 'x'
            New-Item -ItemType Directory -Force -Path $dest | Out-Null
            Write-Host "[Java] Descargando $url"
            Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $archive
            Write-Host '[Java] Extrayendo...'
            if ($ext -eq 'zip') {
                Expand-Archive -LiteralPath $archive -DestinationPath $dest -Force
            } else {
                & tar -xzf $archive -C $dest
                if ($LASTEXITCODE -ne 0) { throw 'No se pudo extraer el JDK.' }
            }
            $jdkHome = $null
            foreach ($d in (Get-ChildItem -LiteralPath $dest -Directory)) {
                $mac = Join-Path (Join-Path $d.FullName 'Contents') 'Home'
                if (Test-Path -LiteralPath (Join-Path (Join-Path $mac 'bin') $JavaName)) { $jdkHome = $mac; break }
                if (Test-Path -LiteralPath (Join-Path (Join-Path $d.FullName 'bin') $JavaName)) { $jdkHome = $d.FullName; break }
            }
            if (-not $jdkHome) { throw 'El archivo descargado no contiene un JDK valido.' }
            if (Test-Path -LiteralPath $CacheDir) { Remove-Item -LiteralPath $CacheDir -Recurse -Force }
            Move-Item -LiteralPath $jdkHome -Destination $CacheDir
            Write-Host "[Java] Instalado en $CacheDir"
        } catch {
            [Console]::Error.WriteLine("Error: $($_.Exception.Message)")
            exit 1
        } finally {
            if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
    $env:JAVA_HOME = $CacheDir
    $sep = [IO.Path]::PathSeparator
    $env:PATH = (Join-Path $CacheDir 'bin') + $sep + $env:PATH
}

# ---- Gradle -----------------------------------------------------------
if ($OnWindows) { $Gradlew = Join-Path $Root 'gradlew.bat' } else { $Gradlew = Join-Path $Root 'gradlew' }

$GArgs = @('clean', 'test', '--no-daemon', "-Dkarate.env=$Env", "-Dkarate.threads=$HilosNum")
if ($Tags) { $GArgs += "-Dkarate.options=--tags $Tags" }
$tagInfo = ''
if ($Tags) { $tagInfo = " | Tags: $Tags" }
Write-Host "[Gradle] Ambiente: $Env | Hilos: $HilosNum$tagInfo"

$sw = [Diagnostics.Stopwatch]::StartNew()
$ErrorActionPreference = 'Continue'
& $Gradlew @GArgs
$RC = $LASTEXITCODE
$ErrorActionPreference = 'Stop'
$sw.Stop()
$Elapsed = [int]$sw.Elapsed.TotalSeconds
if ($null -eq $RC) { $RC = 1 }

# ---- Resumen ----------------------------------------------------------
$ReportDir = Join-Path (Join-Path $Root 'build') 'karate-reports'
$SummaryJson = Join-Path $ReportDir 'karate-summary-json.txt'
$Report = Join-Path $ReportDir 'karate-summary.html'

Write-Host ''
Write-Host '================= RESUMEN ================='
if (Test-Path -LiteralPath $SummaryJson) {
    $txt = Get-Content -LiteralPath $SummaryJson -Raw
    $passed = '?'
    $failed = '?'
    if ($txt -match '"scenariosPassed":(\d+)') { $passed = $Matches[1] }
    if ($txt -match '"scenariosfailed":(\d+)') { $failed = $Matches[1] }
    Write-Host " Escenarios aprobados: $passed"
    Write-Host " Escenarios fallidos:  $failed"
} else {
    Write-Host ' No se encontro el resumen de Karate (la ejecucion pudo fallar antes de las pruebas).'
}
Write-Host " Tiempo total: ${Elapsed}s"
if (Test-Path -LiteralPath $Report) {
    $uri = ([Uri](Resolve-Path -LiteralPath $Report).ProviderPath).AbsoluteUri
    Write-Host " Reporte: $uri"
}
Write-Host " Codigo de salida: $RC"
Write-Host '==========================================='

# ---- Abrir reporte ----------------------------------------------------
if ((-not $NoOpen) -and (Test-Path -LiteralPath $Report)) {
    try {
        if ($OnWindows) {
            Start-Process -FilePath $Report
        } elseif ($OnMac) {
            & open $Report
        } elseif ($env:DISPLAY -or $env:WAYLAND_DISPLAY) {
            & xdg-open $Report
        } else {
            Write-Host 'Sin pantalla detectada: no se abre el reporte.'
        }
    } catch {
        Write-Host "No se pudo abrir el reporte: $($_.Exception.Message)"
    }
}

exit $RC
