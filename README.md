# choucair-api-karate

[![CI](https://github.com/sebasmd-projects/choucair-api-karate/actions/workflows/ci.yml/badge.svg)](https://github.com/sebasmd-projects/choucair-api-karate/actions/workflows/ci.yml)

> El badge refleja el estado del repositorio original; el pipeline se ejecuta solo de forma manual (ver [Ejecutar el pipeline en GitHub (fork)](#ejecutar-el-pipeline-en-github-fork)).

Automatizacion de pruebas de API sobre [Restful-Booker](https://restful-booker.herokuapp.com) con **Karate**, **JUnit 5** y **Gradle**. Cubre los metodos GET, POST, PUT, PATCH y DELETE, ademas de escenarios negativos, validacion de codigos HTTP, de estructura (schemas) y de datos, con datos dinamicos y reutilizacion de features.

## Inicio rapido: un solo comando

Solo necesitas **Git**. El script prepara Java (descarga Amazon Corretto 21 a `~/.choucair/jdk/corretto-21` si no hay uno, sin sudo), ejecuta las pruebas y abre el reporte.

Windows (CMD o PowerShell; `start.bat` tambien funciona con doble clic):

```bat
git clone https://github.com/sebasmd-projects/choucair-api-karate.git
cd choucair-api-karate
start.bat
```

En PowerShell: `.\start.bat` o `.\start.ps1` (si PowerShell bloquea scripts: `powershell -ExecutionPolicy Bypass -File .\start.ps1`). Linux / macOS: `./start.sh`.

Opciones (iguales en `start.bat`, `start.ps1` y `start.sh`; en PowerShell tambien `-Tags`, `-Env`, `-Paralelo`, `-Secuencial`, `-Hilos`, `-SinPreguntas`, `-NoOpen`, `-Help`):

| Opcion | Efecto |
|---|---|
| `--tags "<expresion>"` | Filtra por tags de Karate, p. ej. `--tags "@smoke"` o `--tags "@post,@put"`. |
| `--env dev\|qa` | Ambiente (por defecto `dev`). |
| `--headless` | No aplica (son pruebas de API): se acepta y se ignora con un aviso. |
| `--paralelo` (`--parallel`) | Ejecuta en paralelo (4 hilos por defecto). |
| `--secuencial` | Un solo hilo (`-Dkarate.threads=1`). |
| `--hilos N` (`--threads N`) | Numero de hilos, de 1 a 16. Con `N=1` equivale a `--secuencial`. |
| `--sin-preguntas` (`-y`, `--yes`) | No hace preguntas; usa 4 hilos. |
| `--no-open` | No abre el reporte al terminar. |
| `--help` | Ayuda en espanol. |

Ejemplos: `start.bat --tags "@security" --sin-preguntas`, `start.bat --secuencial`, `start.bat --hilos 8 -y`.

**Preguntas interactivas.** Si ejecutas el script en una terminal y no pasas `--sin-preguntas`, pregunta (cada pregunta se omite si ya indicaste su opcion):

1. `¿Ejecutar en paralelo? [S/n]` (Enter = Si; acepta s/si/y/yes y n/no, sin distinguir mayusculas).
2. Si respondes que si: `¿Cuántos hilos? [4]` (entero de 1 a 16; si el valor no es valido repite la pregunta).

Antes de ejecutar imprime `Configuración: headless=No, paralelo=Sí (4 hilos)` (o `paralelo=No`). Con `paralelo=No` se ejecuta `-Dkarate.threads=1`. Sin terminal interactiva (CI, redirecciones) no pregunta y usa 4 hilos. `headless` no aplica a este proyecto.

Al final imprime aprobados/fallidos, tiempo y la ruta `file://` del reporte; el codigo de salida es el de Gradle. El script solo reutiliza un Java que sea Amazon Corretto 21+ (el que exige el toolchain de `build.gradle`); cualquier otro JDK se ignora y se usa la cache o se descarga Corretto.

### Alternativa: IntelliJ IDEA

1. **Clonar**: `git clone ...`, o *File → New → Project from Version Control*.
2. **Abrir** la carpeta, *Trust project* y esperar la sincronizacion de Gradle (el toolchain descarga Corretto 21 si falta).
3. **Ejecutar**: configuracion **"▶ Ejecutar todas las pruebas"** → *Run*; o `gradlew.bat clean test` (Linux / macOS: `./gradlew clean test`).

**Donde ver el reporte**: al terminar la suite la consola imprime una linea `Reporte Karate: file:///.../build/karate-reports/karate-summary.html`; en IntelliJ basta un clic sobre ese enlace. Tambien esta en `build/karate-reports/karate-summary.html`.

**Solucion de problemas**

- *Gradle no encuentra o no descarga el JDK*: verifica conexion a internet/proxy (la descarga usa `api.foojay.io` y Corretto) o instala Corretto 21 manualmente y reintenta.
- *IntelliJ no muestra las configuraciones*: abre la carpeta raiz como proyecto Gradle y espera la sincronizacion (*Reload All Gradle Projects*).
- *Fallos 5xx o timeouts*: Restful-Booker es un servicio publico y a veces es lento; vuelve a ejecutar.
- *Errores en Windows con comillas*: en PowerShell los `-D` van entre comillas: `.\gradlew.bat clean test "-Dkarate.options=--tags @smoke"`; en CMD: `gradlew.bat clean test -Dkarate.options="--tags @smoke"`.

## Evidencias

Ejecucion del ambiente `dev` de la version 1.4.0 (33 escenarios aprobados, 0 fallidos; la version 1.5.0 suma 39 escenarios de seguridad) en [`docs/evidencias/`](docs/evidencias/):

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
├── start.bat / start.ps1 / start.sh      Inicio rapido plug and play (preguntas de paralelo e hilos)
├── docs/evidencias/                      Resumen de ejecucion y capturas del reporte
├── build.gradle / settings.gradle / gradlew(.bat)
├── .github/workflows/ci.yml             Pipeline de integracion continua
├── .run/*.run.xml                       Configuraciones Gradle de IntelliJ (todas, por tag, @security y secuencial)
├── CHANGELOG.md
└── src/test
    ├── java
    │   ├── karate-config.js             baseUrl por entorno, credenciales, headers, timeouts y retry
    │   └── co/com/choucair/restfulbooker
    │       ├── RestfulBookerTest.java   Runner JUnit 5 paralelo (failCount == 0)
    │       ├── helpers/DataGenerator.java   Datos aleatorios con Datafaker (Java interop)
    │       ├── auth/auth.feature
    │       ├── auth/auth-security.feature       @security: entradas maliciosas y endpoints protegidos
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
        └── data/      booking-template.json, auth-payloads.json (payloads de seguridad)
```

## Prerrequisitos

- **JDK 21**: no hace falta instalarlo; el toolchain de Gradle descarga Amazon Corretto 21 automaticamente si falta.
- **Git**.
- **IntelliJ IDEA** (opcional). El plugin **Karate** es opcional y solo aporta resaltado y ejecucion de `.feature` desde el IDE.
- Acceso a internet hacia `https://restful-booker.herokuapp.com` y Maven Central.

No es necesario instalar Gradle: se usa el wrapper (`gradlew`).

## Ejecucion

### Windows (enfoque principal)

CMD:

```bat
git clone https://github.com/sebasmd-projects/choucair-api-karate.git
cd choucair-api-karate
gradlew.bat clean test
gradlew.bat clean test -Dkarate.options="--tags @smoke"
gradlew.bat clean test -Dkarate.options="--tags @post,@put"
gradlew.bat clean test -Dkarate.threads=1
```

PowerShell (los `-D...` DEBEN ir entre comillas, de lo contrario PowerShell parte el argumento en el punto):

```powershell
.\gradlew.bat clean test
.\gradlew.bat clean test "-Dkarate.options=--tags @smoke"
.\gradlew.bat clean test "-Dkarate.options=--tags @security"
.\gradlew.bat clean test "-Dkarate.threads=1"
```

Abrir el reporte: `start build\karate-reports\karate-summary.html` (CMD) o `Invoke-Item build\karate-reports\karate-summary.html` (PowerShell).

### Linux / macOS

```bash
git clone https://github.com/sebasmd-projects/choucair-api-karate.git
cd choucair-api-karate
./gradlew clean test
./gradlew clean test -Dkarate.options="--tags @smoke"
./gradlew clean test -Dkarate.options="--tags @regression --tags ~@delete"
./gradlew clean test -Dkarate.threads=1
```

### Por tags

Tags disponibles: `@smoke`, `@regression`, `@auth`, `@security`, `@get`, `@post`, `@put`, `@patch`, `@delete`, `@e2e` (y `@hallazgo` si se marca algun escenario como hallazgo, ver [Pruebas de seguridad](#pruebas-de-seguridad)). Varios tags separados por coma se combinan con OR.

### Entorno e hilos

| Parametro | Efecto | Por defecto |
|---|---|---|
| `-Dkarate.env=dev\|qa` | Ambiente (`karate-config.js`) | `dev` |
| `-Dkarate.threads=N` | Hilos del runner paralelo | `4` |
| `-Dkarate.options="--tags ..."` | Filtro por tags | todas |

`karate-config.js` selecciona la configuracion segun `karate.env` (`dev` por defecto y `qa`; ambos apuntan hoy al mismo servicio publico, pero la estructura permite separarlos).

### Ejecucion en paralelo

El runner `RestfulBookerTest` usa `Runner.parallel(N)` con `N = -Dkarate.threads` (4 por defecto). Cada escenario crea y elimina sus propias reservas, por eso los features son independientes y se pueden ejecutar a la vez. `-Dkarate.threads=1` es la ejecucion secuencial (util para depurar o leer el log en orden). `start.bat`/`start.sh` lo resuelven con las preguntas interactivas o con `--paralelo`, `--secuencial` y `--hilos N`.

Tiempos medidos en la version 1.5.0 (72 escenarios, servicio publico, un mismo equipo): 4 hilos 14 s en total (7,3 s de ejecucion de Karate) y 1 hilo 28 s (20,9 s de ejecucion de Karate). Los tiempos dependen de la latencia del servicio.

### Desde IntelliJ

La carpeta `.run/` incluye configuraciones compartidas: "▶ Ejecutar todas las pruebas", una por tag ("Ejecutar pruebas @smoke", `@get`, `@post`, `@put`, `@patch`, `@delete`, `@e2e`, `@security`) y "Ejecutar secuencial (1 hilo)" (`-Dkarate.threads=1`). Aparecen automaticamente al abrir el proyecto como proyecto Gradle.

## Pruebas de seguridad

Feature [`auth/auth-security.feature`](src/test/java/co/com/choucair/restfulbooker/auth/auth-security.feature) (tag `@security`; ejecutar con `-Dkarate.options="--tags @security"` o la configuracion IntelliJ "Ejecutar pruebas @security"). 39 escenarios. Los payloads de `POST /auth` viven en [`data/auth-payloads.json`](src/test/resources/data/auth-payloads.json) (Scenario Outline dinamico, un escenario por payload; el JSON conserva tipos distintos de texto).

Que se valida en **cada** payload de `POST /auth`: no se emite `token`, el status no es 5xx, el `Content-Type` es `application/json` y el cuerpo es exactamente `{ "reason": "Bad credentials" }`.

| Grupo | Payloads | Comportamiento real observado |
|---|---|---|
| Inyeccion SQL | `' OR '1'='1' --`, `admin'--`, `" OR ""="`, `'; DROP TABLE users; --`, `' UNION SELECT 1,2,3 --`, en usuario, en clave y en ambos | 200 `Bad credentials` |
| XSS | `<script>alert('xss')</script>`, `<img src=x onerror=alert(1)>`, `javascript:alert(1)` | 200 `Bad credentials` (no se refleja el payload en la respuesta) |
| Caracteres especiales y unicode | `!@#$%^&*()_+{}[]:;"'<>,.?/~\|`, `ñandú 😀 中文` | 200 `Bad credentials` |
| Vacios | cadenas vacias, solo espacios, usuario o clave vacios | 200 `Bad credentials` |
| Texto muy largo | 5000 caracteres en usuario y clave (generado en el feature) | 200 `Bad credentials` |
| Inyeccion NoSQL | `{"$ne": null}` en usuario y clave, o solo en la clave con usuario `admin` | 200 `Bad credentials` |
| Tipos incorrectos | numero, booleano, `null`, arreglo (incluido `["password123"]` como clave valida), objeto | 200 `Bad credentials` |
| Cuerpo sin campos / campo extra | `{}`; credenciales validas mas un campo extra con `' OR 1=1 --` | `{}`: 200 `Bad credentials`; con credenciales validas el token se emite normalmente (el campo extra se ignora) |
| JSON mal formado | `{"username": "admin", "password": ` | 400 `Bad Request` (`text/plain`), no 5xx |
| Cuerpo de 200 KB | usuario de 200000 caracteres | 413 `Payload Too Large` (`text/plain`), no 5xx |

Control de acceso en `PUT`, `PATCH` y `DELETE /booking/{id}` (se complementan los casos sin token y con token invalido que ya existen en `update-booking.feature` y `delete-booking.feature`, sin duplicarlos):

- Cookie `token` con inyeccion SQL (`' OR 1=1 --`, `admin'--`), con `<script>alert(1)</script>` y vacio: **403**, y un `GET` posterior confirma que la reserva no cambio ni se elimino.
- Cabecera `Authorization` invalida (`Basic` con credenciales falsas, `Bearer` inventado): **403** y la reserva se conserva.
- Identificador con inyeccion en la ruta (`/booking/{id}' OR '1'='1`): el servicio solo lee el numero inicial, asi que devuelve **200 solo con esa reserva** (no expone otras); con un id inexistente o no numerico responde **404**. Nunca 5xx. La prueba crea su propia reserva para no depender del estado del servicio publico.

Respuesta con XSS almacenado: se crea una reserva con `firstname = <script>alert('xss')</script>` y `lastname = <img src=x onerror=alert(1)>`. `GET /booking/{id}` responde `application/json` (tambien con `Accept: text/html`, nunca `text/html`) y devuelve el texto tal cual.

### Hallazgos

- **La API no sanitiza ni escapa las entradas** (XSS almacenado en `firstname`/`lastname`). Como la respuesta es JSON no hay ejecucion en el navegador al consultar la API, pero cualquier cliente que renderice esos campos como HTML (por ejemplo un front-end con `innerHTML`) queda expuesto. Se documenta como riesgo y la prueba fija el comportamiento actual.
- **Ningun payload produjo un 5xx**, por lo que no hay escenarios marcados `@hallazgo` ni excluidos del runner. Si en el futuro algun payload devuelve 5xx, se debe marcar con `@hallazgo`, excluirlo del runner por defecto solo si rompe la suite y registrarlo aqui.
- La API acepta `Authorization: Basic` con las credenciales de administrador como alternativa a la cookie `token` (comportamiento documentado del servicio, no cubierto con credenciales validas para no alterar datos compartidos).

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
| Seguridad | `POST /auth` con SQLi, XSS, NoSQL, caracteres especiales, unicode, vacios, texto largo y tipos incorrectos | sin `token`, sin 5xx, `application/json`; JSON mal formado 400; cuerpo de 200 KB 413 | `auth-security.feature` |
| Seguridad | PUT, PATCH y DELETE con token inyectado, vacio o `Authorization` invalida; id con inyeccion | 403 y la reserva no cambia; el id inyectado solo devuelve su propia reserva (404 si no existe) | `auth-security.feature` |
| Seguridad | XSS almacenado en `firstname` y `lastname` | `application/json` con el texto literal (la API no sanitiza) | `auth-security.feature` |
| GET | `/booking` | 200, lista con schema `booking-ids-schema.json` | `get-booking.feature` |
| GET | `/booking?firstname=` | 200, contiene el id de la reserva creada; filtro sin coincidencias devuelve `[]` | `get-booking.feature` |
| GET | `/booking/{id}` | 200, schema y datos iguales a los enviados; 404 para ids inexistentes | `get-booking.feature` |
| POST | `/booking` | 200, schema, datos enviados = recibidos, `bookingid` dinamico y reutilizado en un GET; 500 con cuerpo incompleto | `create-booking.feature` |
| PUT | `/booking/{id}` (token) | 200, actualizacion total verificada con GET | `update-booking.feature` |
| PATCH | `/booking/{id}` (token) | 200, actualizacion parcial conservando los demas campos | `update-booking.feature` |
| DELETE | `/booking/{id}` (token) | 201; GET posterior 404; segundo DELETE 405 | `delete-booking.feature` |
| Negativos | PUT, PATCH y DELETE sin token o con token invalido | 403 y la reserva no cambia | `update-booking.feature`, `delete-booking.feature` |
| E2E | crear, consultar, PUT, PATCH, DELETE, 404 | flujo completo | `booking-lifecycle.feature` |

Total: 72 escenarios (incluyendo filas de Scenario Outline): 33 funcionales y 39 de seguridad (`@security`).

## Notas sobre el servicio

Restful-Booker es un servicio publico de demostracion que comparte datos entre usuarios y a veces responde lento o con errores 5xx. Por eso `karate-config.js` define `connectTimeout`, `readTimeout` y `retry` acotados, y las pruebas crean sus propias reservas en lugar de depender de datos existentes. Los fallos reales no se ocultan: el runner exige `failCount == 0`.

## Versionamiento

Semantico `MAYOR.MENOR.FIX`. Cada version se registra en [`CHANGELOG.md`](CHANGELOG.md) y se etiqueta como `vMAYOR.MENOR.FIX`. Formato de commit:

```
MAYOR.MENOR.FIX Titulo: breve descripcion

* cambio
* cambio
```
