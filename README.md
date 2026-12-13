# choucair-api-karate

[![CI](https://github.com/sebasmd-projects/choucair-api-karate/actions/workflows/ci.yml/badge.svg)](https://github.com/sebasmd-projects/choucair-api-karate/actions/workflows/ci.yml)

> El badge refleja el estado del repositorio original; el pipeline se ejecuta solo de forma manual (ver [Ejecutar el pipeline en GitHub (fork)](#ejecutar-el-pipeline-en-github-fork)).

Automatizacion de pruebas de API sobre [Restful-Booker](https://restful-booker.herokuapp.com) con **Karate**, **JUnit 5** y **Gradle**. Cubre los metodos GET, POST, PUT, PATCH y DELETE, ademas de escenarios negativos, validacion de codigos HTTP, de estructura (schemas) y de datos, con datos dinamicos y reutilizacion de features.

## Inicio rapido: un solo comando

Solo necesitas **Git**. El script prepara Java (descarga Amazon Corretto 21 a `~/.choucair/jdk/corretto-21` si no hay uno, sin sudo), ejecuta las pruebas y abre el reporte.

```bash
git clone https://github.com/sebasmd-projects/choucair-api-karate.git
cd choucair-api-karate
./start.sh          # Linux / macOS
start.bat           # Windows (tambien doble clic)
```

Opciones (iguales en `start.sh`, `start.ps1` y `start.bat`; en PowerShell tambien `-Tags`, `-Env`, `-NoOpen`, `-Help`):

| Opcion | Efecto |
|---|---|
| `--tags "<expresion>"` | Filtra por tags de Karate, p. ej. `--tags "@smoke"` o `--tags "@post,@put"`. |
| `--env dev\|qa` | Ambiente (por defecto `dev`). |
| `--headless` | No aplica (son pruebas de API): se acepta y se ignora con un aviso. |
| `--no-open` | No abre el reporte al terminar. |
| `--help` | Ayuda en espanol. |

Al final imprime aprobados/fallidos, tiempo y la ruta `file://` del reporte; el codigo de salida es el de Gradle. El script solo reutiliza un Java que sea Amazon Corretto 21+ (el que exige el toolchain de `build.gradle`); cualquier otro JDK se ignora y se usa la cache o se descarga Corretto.

### Alternativa: IntelliJ IDEA

1. **Clonar**: `git clone ...`, o *File → New → Project from Version Control*.
2. **Abrir** la carpeta, *Trust project* y esperar la sincronizacion de Gradle (el toolchain descarga Corretto 21 si falta).
3. **Ejecutar**: configuracion **"▶ Ejecutar todas las pruebas"** → *Run*; o `./gradlew clean test` (Windows: `gradlew.bat clean test`).

**Donde ver el reporte**: al terminar la suite la consola imprime una linea `Reporte Karate: file:///.../build/karate-reports/karate-summary.html`; en IntelliJ basta un clic sobre ese enlace. Tambien esta en `build/karate-reports/karate-summary.html`.

**Solucion de problemas**

- *Gradle no encuentra o no descarga el JDK*: verifica conexion a internet/proxy (la descarga usa `api.foojay.io` y Corretto) o instala Corretto 21 manualmente y reintenta.
- *IntelliJ no muestra las configuraciones*: abre la carpeta raiz como proyecto Gradle y espera la sincronizacion (*Reload All Gradle Projects*).
- *Fallos 5xx o timeouts*: Restful-Booker es un servicio publico y a veces es lento; vuelve a ejecutar.
- *Errores en Windows con comillas*: usa `"-Dkarate.options=--tags @smoke"` en PowerShell.

## Evidencias

Ejecucion del ambiente `dev` (33 escenarios aprobados, 0 fallidos) en [`docs/evidencias/`](docs/evidencias/):

- [`resumen-ejecucion.txt`](docs/evidencias/resumen-ejecucion.txt): fecha, versiones, resultados y tiempo.
- Resumen del reporte Karate: ![Resumen Karate](docs/evidencias/karate-summary.png)
- Detalle de `booking-lifecycle`: ![Ciclo de vida de una reserva](docs/evidencias/booking-lifecycle.png)

## Stack

| Componente | Version |
|---|---|
| Java (Amazon Corretto) | 21 |
| Gradle (wrapper) | 9.3.1 |
| Karate (`io.karatelabs:karate-junit5`) | 1.5.2 |
| JUnit Jupiter (BOM `org.junit:junit-bom`) | 5.11.4 |
| Datafaker (`net.datafaker:datafaker`) | 3.0.0 |
| CI | GitHub Actions |

## Dependencias

Todas se declaran en `build.gradle` y se usan en el proyecto. Las versiones de JUnit se alinean con `platform('org.junit:junit-bom:5.11.4')`.

| Dependencia | Alcance | Proposito |
|---|---|---|
| `io.karatelabs:karate-junit5:1.5.2` | testImplementation | Motor de Karate: features Gherkin, llamadas HTTP, validaciones y reportes. |
| `net.datafaker:datafaker:3.0.0` | testImplementation | Datos aleatorios para las reservas (`DataGenerator`). |
| `org.junit:junit-bom:5.11.4` | platform | Alinea las versiones de todos los artefactos JUnit. |
| `org.junit.jupiter:junit-jupiter` | testImplementation | API y motor de JUnit 5 del runner `RestfulBookerTest`. |
| `org.junit.platform:junit-platform-launcher` | testRuntimeOnly | Launcher que Gradle 9 necesita para ejecutar JUnit Platform. |

## Estructura

```
.
├── start.sh / start.ps1 / start.bat      Inicio rapido plug and play
├── docs/evidencias/                      Resumen de ejecucion y capturas del reporte
├── build.gradle / settings.gradle / gradlew(.bat)
├── .github/workflows/ci.yml             Pipeline de integracion continua
├── .run/*.run.xml                       Configuraciones Gradle de IntelliJ (todas y por tag)
├── CHANGELOG.md
└── src/test
    ├── java
    │   ├── karate-config.js             baseUrl por entorno, credenciales, headers, timeouts y retry
    │   └── co/com/choucair/restfulbooker
    │       ├── RestfulBookerTest.java   Runner JUnit 5 paralelo (failCount == 0)
    │       ├── helpers/DataGenerator.java   Datos aleatorios con Datafaker (Java interop)
    │       ├── auth/auth.feature
    │       ├── common/create-token.feature      @ignore, reutilizable con callonce
    │       ├── common/create-booking.feature    @ignore, reutilizable con call
    │       └── booking/
    │           ├── get-booking.feature
    │           ├── create-booking.feature
    │           ├── update-booking.feature
    │           ├── delete-booking.feature
    │           └── booking-lifecycle.feature
    └── resources
        ├── schemas/   booking-schema.json, booking-response-schema.json, booking-ids-schema.json
        └── data/      booking-template.json
```

## Prerrequisitos

- **JDK 21**: no hace falta instalarlo; el toolchain de Gradle descarga Amazon Corretto 21 automaticamente si falta.
- **Git**.
- **IntelliJ IDEA** (opcional). El plugin **Karate** es opcional y solo aporta resaltado y ejecucion de `.feature` desde el IDE.
- Acceso a internet hacia `https://restful-booker.herokuapp.com` y Maven Central.

No es necesario instalar Gradle: se usa el wrapper (`gradlew`).

## Ejecucion

Linux / macOS:

```bash
git clone https://github.com/sebasmd-projects/choucair-api-karate.git
cd choucair-api-karate
./gradlew clean test
```

Windows (PowerShell o CMD):

```powershell
.\gradlew.bat clean test
```

### Por tags

Tags disponibles: `@smoke`, `@regression`, `@auth`, `@get`, `@post`, `@put`, `@patch`, `@delete`, `@e2e`.

```bash
# Linux / macOS
./gradlew clean test -Dkarate.options="--tags @smoke"
./gradlew clean test -Dkarate.options="--tags @post,@put"      # OR
./gradlew clean test -Dkarate.options="--tags @regression --tags ~@delete"
```

```powershell
# Windows PowerShell (comillas alrededor de todo el argumento)
.\gradlew.bat clean test "-Dkarate.options=--tags @smoke"
```

### Entorno e hilos

```bash
./gradlew clean test -Dkarate.env=dev          # por defecto: dev
./gradlew clean test -Dkarate.threads=2        # hilos del runner paralelo (por defecto 4)
```

`karate-config.js` selecciona la configuracion segun `karate.env` (`dev` por defecto y `qa`; ambos apuntan hoy al mismo servicio publico, pero la estructura permite separarlos).

### Desde IntelliJ

La carpeta `.run/` incluye configuraciones compartidas: "▶ Ejecutar todas las pruebas" y una por tag ("Ejecutar pruebas @smoke", `@get`, `@post`, `@put`, `@patch`, `@delete`, `@e2e`). Aparecen automaticamente al abrir el proyecto como proyecto Gradle.

## Reportes

Tras la ejecucion se generan en `build/karate-reports/`:

- `karate-summary.html`: resumen navegable (abrir en el navegador).
- `karate-summary-json.txt`: resumen en JSON (lo usa el pipeline).
- Un `.html` por feature y los JSON en formato Cucumber (`*.json`).

El reporte estandar de Gradle queda en `build/reports/tests/test/index.html`.

## Integracion continua

El workflow [`ci.yml`](.github/workflows/ci.yml) se ejecuta en GitHub Actions (`ubuntu-latest`) con Corretto 21 **solo de forma manual** (`workflow_dispatch`): no se dispara con `push`, `pull_request` ni de forma programada. Publica un resumen en la pagina del run y sube `build/karate-reports` como artefacto `karate-report`. Incluye un paso "Información del ambiente" (versiones de Java, Gradle y SO) y ejecuta Gradle con `--no-daemon`.

### Ejecutar el pipeline en GitHub (fork)

1. **Fork**: en GitHub pulsa *Fork* sobre este repositorio y crea la copia en tu cuenta.
2. **Habilitar workflows**: en tu fork abre la pestana **Actions** y pulsa **I understand my workflows, go ahead and enable them**.
3. **Ejecutar**: elige el workflow **CI** en la lista izquierda, pulsa **Run workflow**, completa los parametros y confirma.
4. **Reporte**: al terminar el run, descarga el artefacto **karate-report** (seccion *Artifacts* al final de la pagina del run), descomprimelo y abre `karate-summary.html`. El resumen de resultados aparece en la misma pagina del run.

### Parametros

| Parametro | Valores | Efecto |
|---|---|---|
| `tags` | vacio (todas), `@smoke`, `@delete`, ... | Se pasa como `-Dkarate.options="--tags ..."` solo si no esta vacio. |
| `environment` | `dev` (defecto), `qa` | Se pasa como `-Dkarate.env=...`. |

## Cobertura

| Metodo | Endpoint | Validacion | Feature |
|---|---|---|---|
| POST | `/auth` | 200, token generado (`#string`); credenciales invalidas devuelven `Bad credentials` (Scenario Outline) | `auth.feature` |
| GET | `/booking` | 200, lista con schema `booking-ids-schema.json` | `get-booking.feature` |
| GET | `/booking?firstname=` | 200, contiene el id de la reserva creada; filtro sin coincidencias devuelve `[]` | `get-booking.feature` |
| GET | `/booking/{id}` | 200, schema y datos iguales a los enviados; 404 para ids inexistentes | `get-booking.feature` |
| POST | `/booking` | 200, schema, datos enviados = recibidos, `bookingid` dinamico y reutilizado en un GET; 500 con cuerpo incompleto | `create-booking.feature` |
| PUT | `/booking/{id}` (token) | 200, actualizacion total verificada con GET | `update-booking.feature` |
| PATCH | `/booking/{id}` (token) | 200, actualizacion parcial conservando los demas campos | `update-booking.feature` |
| DELETE | `/booking/{id}` (token) | 201; GET posterior 404; segundo DELETE 405 | `delete-booking.feature` |
| Negativos | PUT, PATCH y DELETE sin token o con token invalido | 403 y la reserva no cambia | `update-booking.feature`, `delete-booking.feature` |
| E2E | crear, consultar, PUT, PATCH, DELETE, 404 | flujo completo | `booking-lifecycle.feature` |

Total: 33 escenarios (incluyendo filas de Scenario Outline).

## Notas sobre el servicio

Restful-Booker es un servicio publico de demostracion que comparte datos entre usuarios y a veces responde lento o con errores 5xx. Por eso `karate-config.js` define `connectTimeout`, `readTimeout` y `retry` acotados, y las pruebas crean sus propias reservas en lugar de depender de datos existentes. Los fallos reales no se ocultan: el runner exige `failCount == 0`.

## Versionamiento

Semantico `MAYOR.MENOR.FIX`. Cada version se registra en [`CHANGELOG.md`](CHANGELOG.md) y se etiqueta como `vMAYOR.MENOR.FIX`. Formato de commit:

```
MAYOR.MENOR.FIX Titulo: breve descripcion

* cambio
* cambio
```
