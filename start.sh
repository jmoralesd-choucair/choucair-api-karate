#!/usr/bin/env bash
# Inicio rapido: prepara Java, ejecuta las pruebas Karate y abre el reporte.
# Uso: ./start.sh [--tags "<expresion>"] [--env dev|qa] [--headless] [--paralelo|--secuencial] [--hilos N]
#                 [--sin-preguntas] [--no-open] [--help]

PROJECT="choucair-api-karate"
VERSION="1.5.1"
CACHE_DIR="${HOME:-/tmp}/.choucair/jdk/corretto-21"

# Locale UTF-8: con un locale POSIX/C, Gradle falla al borrar reportes con tildes en el nombre.
case "${LC_ALL:-${LC_CTYPE:-${LANG:-}}}" in
  *[Uu][Tt][Ff]-8*|*[Uu][Tt][Ff]8*) ;;
  *) if [ "$(uname -s)" = "Darwin" ]; then export LC_ALL=en_US.UTF-8; else export LC_ALL=C.UTF-8; fi ;;
esac

TAGS=""
ENV_NAME="dev"
NO_OPEN=0
PARALELO=""        # 1 = paralelo, 0 = secuencial, vacio = sin decidir (se pregunta o se usa el valor por defecto)
HILOS=""
HILOS_DEFECTO=4
SIN_PREGUNTAS=0

uso() {
  cat <<USO
$PROJECT $VERSION - Inicio rapido (Karate + Gradle)

Uso: ./start.sh [opciones]

Opciones:
  --tags "<expresion>"  Filtra por tags de Karate (ej. --tags "@smoke" o "@post,@put").
  --env dev|qa          Ambiente de ejecucion (por defecto: dev).
  --headless            No aplica en este proyecto (API): se acepta y se ignora con aviso.
  --paralelo, --parallel
                        Ejecuta los escenarios en paralelo (por defecto 4 hilos).
  --secuencial          Ejecuta con un solo hilo (-Dkarate.threads=1).
  --hilos N, --threads N
                        Numero de hilos (1 a 16). Con N=1 equivale a --secuencial.
  --sin-preguntas, -y, --yes
                        No hace preguntas interactivas; usa los valores por defecto (paralelo con 4 hilos).
  --no-open             No abrir el reporte al terminar.
  --help                Muestra esta ayuda.

Si la sesion es interactiva y no se indica --sin-preguntas, pregunta si se ejecuta en paralelo y con cuantos hilos
(cada pregunta se omite si ya se indico su opcion).

Requiere solo Git. Si no hay Amazon Corretto 21+ (el que exige el toolchain de Gradle) se descarga Amazon Corretto 21 a
~/.choucair/jdk/corretto-21 (sin sudo). El codigo de salida es el de Gradle.
USO
}

while [ $# -gt 0 ]; do
  case "$1" in
    --tags)
      if [ $# -lt 2 ]; then echo "Error: --tags requiere un valor." >&2; exit 2; fi
      TAGS="$2"; shift 2 ;;
    --tags=*) TAGS="${1#--tags=}"; shift ;;
    --env)
      if [ $# -lt 2 ]; then echo "Error: --env requiere dev o qa." >&2; exit 2; fi
      ENV_NAME="$2"; shift 2 ;;
    --env=*) ENV_NAME="${1#--env=}"; shift ;;
    --headless)
      echo "Aviso: --headless no aplica en este proyecto (pruebas de API); se ignora."
      shift ;;
    --paralelo|--parallel) PARALELO=1; shift ;;
    --secuencial) PARALELO=0; shift ;;
    --hilos|--threads)
      if [ $# -lt 2 ]; then echo "Error: $1 requiere un numero entre 1 y 16." >&2; exit 2; fi
      HILOS="$2"; shift 2 ;;
    --hilos=*|--threads=*) HILOS="${1#*=}"; shift ;;
    --sin-preguntas|-y|--yes) SIN_PREGUNTAS=1; shift ;;
    --no-open) NO_OPEN=1; shift ;;
    --help|-h) uso; exit 0 ;;
    *) echo "Error: opcion desconocida '$1'." >&2; echo >&2; uso >&2; exit 2 ;;
  esac
done

case "$ENV_NAME" in
  dev|qa) ;;
  *) echo "Error: --env debe ser dev o qa (recibido '$ENV_NAME')." >&2; exit 2 ;;
esac

es_hilos_valido() {
  case "$1" in
    ''|*[!0-9]*) return 1 ;;
  esac
  [ "${#1}" -le 2 ] && [ "$1" -ge 1 ] && [ "$1" -le 16 ]
}

if [ -n "$HILOS" ] && ! es_hilos_valido "$HILOS"; then
  echo "Error: --hilos debe ser un entero entre 1 y 16 (recibido '$HILOS')." >&2; exit 2
fi
if [ "$PARALELO" = "0" ] && [ -n "$HILOS" ] && [ "$HILOS" -gt 1 ]; then
  echo "Aviso: --secuencial prevalece sobre --hilos $HILOS; se usa 1 hilo."
  HILOS=1
fi
if [ -z "$PARALELO" ] && [ -n "$HILOS" ]; then
  if [ "$HILOS" -gt 1 ]; then PARALELO=1; else PARALELO=0; fi
fi

cd "$(dirname "$0")" || exit 1
ROOT="$(pwd)"

echo "=============================================="
echo " $PROJECT v$VERSION"
echo "=============================================="

# ---- Preguntas interactivas ---------------------------------------------
# Respuesta s/si/y/yes -> 0, n/no -> 1. Enter = valor por defecto ($2: s o n). Repite si no es valida.
preguntar_si_no() {
  local texto="$1" defecto="$2" resp
  while true; do
    printf '%s ' "$texto"
    IFS= read -r resp || resp=""
    resp="$(printf '%s' "$resp" | tr '[:upper:]' '[:lower:]')"
    [ -z "$resp" ] && resp="$defecto"
    case "$resp" in
      s|si|sí|y|yes) return 0 ;;
      n|no) return 1 ;;
      *) echo "Respuesta no valida: escribe s o n." ;;
    esac
  done
}

preguntar_hilos() {
  local resp
  while true; do
    printf '¿Cuántos hilos? [%s] ' "$HILOS_DEFECTO"
    IFS= read -r resp || resp=""
    [ -z "$resp" ] && resp="$HILOS_DEFECTO"
    if es_hilos_valido "$resp"; then HILOS="$resp"; return 0; fi
    echo "Valor no valido: escribe un entero entre 1 y 16."
  done
}

INTERACTIVO=0
if [ "$SIN_PREGUNTAS" -eq 0 ] && [ -t 0 ] && [ -t 1 ]; then INTERACTIVO=1; fi

if [ "$INTERACTIVO" -eq 1 ] && [ -z "$PARALELO" ]; then
  if preguntar_si_no "¿Ejecutar en paralelo? [S/n]" "s"; then PARALELO=1; else PARALELO=0; fi
fi
if [ -z "$PARALELO" ]; then PARALELO=1; fi    # sin preguntas: por defecto 4 hilos, como hoy

if [ "$PARALELO" -eq 1 ]; then
  if [ -z "$HILOS" ] && [ "$INTERACTIVO" -eq 1 ]; then preguntar_hilos; fi
  if [ -z "$HILOS" ]; then HILOS="$HILOS_DEFECTO"; fi
  if [ "$HILOS" -le 1 ]; then PARALELO=0; HILOS=1; fi
else
  HILOS=1
fi

if [ "$PARALELO" -eq 1 ]; then
  echo "Configuración: headless=No, paralelo=Sí ($HILOS hilos)"
else
  echo "Configuración: headless=No, paralelo=No"
fi

# ---- Java -------------------------------------------------------------
java_major() {
  # $1 = ejecutable java; imprime la version mayor o nada
  local line ver
  line="$("$1" -version 2>&1 | grep ' version "' | head -n 1)" || return 0
  ver="${line#*\"}"
  ver="${ver%%\"*}"
  case "$ver" in
    1.*) ver="${ver#1.}" ;;
  esac
  ver="${ver%%[!0-9]*}"
  echo "$ver"
}

java_ok() {
  # El toolchain de build.gradle exige Amazon Corretto 21: se acepta solo ese JDK (o superior).
  local m
  [ -x "$1" ] || return 1
  "$1" -version 2>&1 | grep -qi 'corretto' || return 1
  m="$(java_major "$1")"
  [ -n "$m" ] && [ "$m" -ge 21 ] 2>/dev/null
}

JAVA_FOUND=0
if [ -n "${JAVA_HOME:-}" ] && java_ok "$JAVA_HOME/bin/java"; then
  echo "[Java] Usando JAVA_HOME: $JAVA_HOME"
  JAVA_FOUND=1
elif command -v java >/dev/null 2>&1 && java_ok "$(command -v java)"; then
  echo "[Java] Usando java del PATH: $(command -v java)"
  JAVA_FOUND=1
fi

if [ "$JAVA_FOUND" -eq 0 ]; then
  if java_ok "$CACHE_DIR/bin/java"; then
    echo "[Java] Usando cache: $CACHE_DIR"
  else
    echo "[Java] No se encontro Amazon Corretto 21+. Descargando Amazon Corretto 21 (una sola vez)..."
    os="$(uname -s)"; arch="$(uname -m)"
    case "$os" in
      Linux) plat="linux" ;;
      Darwin) plat="macos" ;;
      *) echo "Error: sistema no soportado ($os). Instala Java 17+ manualmente." >&2; exit 1 ;;
    esac
    case "$arch" in
      x86_64|amd64) carch="x64" ;;
      aarch64|arm64) carch="aarch64" ;;
      *) echo "Error: arquitectura no soportada ($arch)." >&2; exit 1 ;;
    esac
    url="https://corretto.aws/downloads/latest/amazon-corretto-21-$carch-$plat-jdk.tar.gz"
    parent="$(dirname "$CACHE_DIR")"
    mkdir -p "$parent" || { echo "Error: no se pudo crear $parent." >&2; exit 1; }
    tmp="$(mktemp -d "$parent/tmp.XXXXXX")" || { echo "Error: no se pudo crear un directorio temporal." >&2; exit 1; }
    cleanup_tmp() { rm -rf "$tmp"; }
    trap cleanup_tmp EXIT
    echo "[Java] Descargando $url"
    if command -v curl >/dev/null 2>&1; then
      curl -fL --retry 3 --progress-bar -o "$tmp/jdk.tar.gz" "$url" || { echo "Error: fallo la descarga de Corretto." >&2; exit 1; }
    elif command -v wget >/dev/null 2>&1; then
      wget -O "$tmp/jdk.tar.gz" "$url" || { echo "Error: fallo la descarga de Corretto." >&2; exit 1; }
    else
      echo "Error: se necesita curl o wget para descargar Java." >&2; exit 1
    fi
    echo "[Java] Extrayendo..."
    mkdir -p "$tmp/x"
    tar -xzf "$tmp/jdk.tar.gz" -C "$tmp/x" || { echo "Error: no se pudo extraer el JDK." >&2; exit 1; }
    jdkhome=""
    for d in "$tmp"/x/*; do
      if [ -x "$d/Contents/Home/bin/java" ]; then jdkhome="$d/Contents/Home"; break; fi
      if [ -x "$d/bin/java" ]; then jdkhome="$d"; break; fi
    done
    [ -n "$jdkhome" ] || { echo "Error: el archivo descargado no contiene un JDK valido." >&2; exit 1; }
    rm -rf "$CACHE_DIR"
    mv "$jdkhome" "$CACHE_DIR" || { echo "Error: no se pudo instalar en $CACHE_DIR." >&2; exit 1; }
    cleanup_tmp
    trap - EXIT
    echo "[Java] Instalado en $CACHE_DIR"
  fi
  JAVA_HOME="$CACHE_DIR"
fi

if [ "$JAVA_FOUND" -eq 0 ]; then
  export JAVA_HOME
  PATH="$JAVA_HOME/bin:$PATH"
  export PATH
fi

# ---- Gradle -----------------------------------------------------------
[ -x "$ROOT/gradlew" ] || chmod +x "$ROOT/gradlew" 2>/dev/null

echo "[Gradle] Ambiente: $ENV_NAME | Hilos: $HILOS${TAGS:+ | Tags: $TAGS}"
set -- clean test --no-daemon "-Dkarate.env=$ENV_NAME" "-Dkarate.threads=$HILOS"
if [ -n "$TAGS" ]; then
  set -- "$@" "-Dkarate.options=--tags $TAGS"
fi

START_TS=$(date +%s)
"$ROOT/gradlew" "$@"
RC=$?
ELAPSED=$(( $(date +%s) - START_TS ))

# ---- Resumen ----------------------------------------------------------
REPORT_DIR="$ROOT/build/karate-reports"
SUMMARY_JSON="$REPORT_DIR/karate-summary-json.txt"
REPORT="$REPORT_DIR/karate-summary.html"

echo
echo "================= RESUMEN ================="
if [ -f "$SUMMARY_JSON" ]; then
  passed="$(grep -o '"scenariosPassed":[0-9]*' "$SUMMARY_JSON" | head -n 1 | cut -d: -f2)"
  failed="$(grep -o '"scenariosfailed":[0-9]*' "$SUMMARY_JSON" | head -n 1 | cut -d: -f2)"
  echo " Escenarios aprobados: ${passed:-?}"
  echo " Escenarios fallidos:  ${failed:-?}"
else
  echo " No se encontro el resumen de Karate (la ejecucion pudo fallar antes de las pruebas)."
fi
echo " Tiempo total: ${ELAPSED}s"
if [ -f "$REPORT" ]; then
  echo " Reporte: file://$REPORT"
fi
echo " Codigo de salida: $RC"
echo "==========================================="

# ---- Abrir reporte ----------------------------------------------------
if [ "$NO_OPEN" -eq 0 ] && [ -f "$REPORT" ]; then
  case "$(uname -s)" in
    Darwin) open "$REPORT" >/dev/null 2>&1 || true ;;
    *)
      if [ -n "${DISPLAY:-}" ] || [ -n "${WAYLAND_DISPLAY:-}" ]; then
        if command -v xdg-open >/dev/null 2>&1; then
          xdg-open "$REPORT" >/dev/null 2>&1 || true
        fi
      else
        echo "Sin pantalla detectada: no se abre el reporte."
      fi ;;
  esac
fi

exit "$RC"
