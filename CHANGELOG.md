# Changelog

Formato basado en versionamiento semantico `MAYOR.MENOR.FIX`.

## [1.5.1] - 2026-12-14
### Corregido
- Escenario de id con inyeccion en la ruta: crea su propia reserva y valida que `/booking/{id}' OR '1'='1` devuelve solo esa reserva (el servicio lee el numero inicial del id) y que con un id inexistente o no numerico responde 404. Antes dependia de que la reserva 1 no existiera en el servicio publico compartido.
- README: comportamiento real del id con inyeccion. Version del proyecto 1.5.1.

## [1.5.0] - 2026-12-14
### Agregado
- `auth/auth-security.feature` (`@security`, 39 escenarios): `POST /auth` con SQLi, XSS, NoSQL, caracteres especiales, unicode, vacios, solo espacios, texto largo y tipos incorrectos (payloads en `data/auth-payloads.json`); JSON mal formado (400) y cuerpo de 200 KB (413); PUT, PATCH y DELETE con token inyectado, vacio o cabecera `Authorization` invalida (403); id con inyeccion (404); respuesta `application/json` con XSS almacenado en `firstname`. Ningun payload dio 5xx.
- `start.sh`, `start.ps1` y `start.bat`: pregunta interactiva de paralelo y numero de hilos (4 por defecto) y flags `--paralelo` (`--parallel`), `--secuencial`, `--hilos N` (`--threads N`) y `--sin-preguntas` (`-y`, `--yes`); paralelo=No ejecuta `-Dkarate.threads=1`. Imprime la linea `Configuración: ...`.
- Configuraciones IntelliJ "Ejecutar pruebas @security" y "Ejecutar secuencial (1 hilo)".
### Cambiado
- `start.ps1` se guarda con BOM UTF-8 para que Windows PowerShell 5.1 lea los textos con tildes.
- README con enfoque principal Windows (CMD y PowerShell), secciones "Pruebas de seguridad" y "Ejecucion en paralelo", y cobertura actualizada (72 escenarios).
- Version del proyecto 1.5.0.

## [1.4.1] - 2026-12-13
### Corregido
- `start.sh` y `start.ps1` fuerzan un locale UTF-8 en Linux y macOS cuando el sistema usa POSIX/C, igual que el repo web.
- Version del proyecto 1.4.1.

## [1.4.0] - 2026-12-13
### Agregado
- Scripts `start.sh`, `start.ps1` y `start.bat`: preparan Java (reutilizan Amazon Corretto 21+ o descargan Corretto 21 a `~/.choucair/jdk/corretto-21`), ejecutan `clean test`, muestran el resumen y abren el reporte. Opciones `--tags`, `--env dev|qa`, `--no-open`, `--help`; `--headless` se acepta y se ignora con aviso.
- `.gitattributes` con `*.ps1` en CRLF; `start.sh` ejecutable.
- `docs/evidencias/` con `resumen-ejecucion.txt` y capturas PNG del reporte Karate.
### Cambiado
- README: "Inicio rapido: un solo comando" (IntelliJ queda como alternativa) y seccion "Evidencias".
- Version del proyecto 1.4.0.

## [1.3.0] - 2026-12-13
### Cambiado
- Workflow `ci.yml`: unico disparador `workflow_dispatch` (se eliminan `push`, `pull_request` y `schedule`), pensado para ejecutarse desde un fork.
- Entradas vacias seguras (`tags` vacio no genera argumentos, `environment` cae a `dev`), `--no-daemon` tambien en `--version` y artefacto renombrado a `karate-report`; validado con actionlint y shellcheck.
- README: seccion "Ejecutar el pipeline en GitHub (fork)"; se retira el texto de ejecucion en push y diaria y se aclara que el badge refleja el repositorio original.
- Version del proyecto 1.3.0.

## [1.2.0] - 2026-12-03
### Agregado
- Seccion "Inicio rapido (3 pasos)" en el README (clonar, abrir en IntelliJ, ejecutar) y solucion de problemas.
- Plugin `org.gradle.toolchains.foojay-resolver-convention` 1.0.0 y `vendor = JvmVendorSpec.AMAZON`: Gradle descarga Amazon Corretto 21 si no esta instalado.
- Al terminar la suite se imprime el enlace `file:///.../build/karate-reports/karate-summary.html` (runner y tarea `test`).
### Cambiado
- Configuraciones de IntelliJ renombradas ("▶ Ejecutar todas las pruebas", "Ejecutar pruebas @tag"); se eliminan `@auth` y `@regression`.

## [1.1.0] - 2026-12-01
### Agregado
- Workflow `workflow_dispatch` con parametros `tags` (vacio = todas) y `environment` (dev/qa), pasados como `karate.options` y `karate.env`.
- Paso "Información del ambiente" (Java, Gradle, SO) y ejecucion con `--no-daemon`.
- Tabla "Dependencias" en el README con el proposito de cada una.
### Cambiado
- `karate-config.js` selecciona la configuracion por `karate.env` (dev por defecto, qa).
- JUnit alineado mediante `junit-bom` 5.11.4 (Jupiter y launcher sin versiones sueltas).

## [1.0.1] - 2026-12-01
### Corregido
- CI: el resumen de resultados pasa a un script (`.github/scripts/karate_summary.py`) y el workflow queda mas simple.

## [1.0.0] - 2026-12-01
### Agregado
- README completo (stack, estructura, ejecucion por SO, tags, entorno, reportes, CI, cobertura).
- Configuraciones de IntelliJ en `.run/` (todas las pruebas y una por tag).
- Evidencia de ejecucion: 33 escenarios exitosos, 0 fallidos.

## [0.5.0] - 2026-12-01
### Agregado
- Workflow de GitHub Actions `.github/workflows/ci.yml` (push/pull_request a `main`, `workflow_dispatch` y cron diario).
- Java 21 Corretto, cache de Gradle, resumen en `$GITHUB_STEP_SUMMARY` y reportes como artefacto.

## [0.4.0] - 2026-12-01
### Agregado
- `update-booking.feature`: PUT (total) y PATCH (parcial) con token en `Cookie`, Scenario Outline por campo y 403 sin token o con token invalido.
- `delete-booking.feature`: DELETE 201 seguido de GET 404, 403 sin token y segundo DELETE (405).
- `booking-lifecycle.feature`: flujo E2E crear, consultar, PUT, PATCH, DELETE y 404.
- Token compartido con `callonce` dentro de cada feature.

## [0.3.0] - 2026-12-01
### Agregado
- `create-booking.feature`: POST /booking con datos aleatorios (Datafaker), plantilla JSON y Scenario Outline.
- Validacion de schema de respuesta, datos enviados = recibidos y `bookingid` dinamico reutilizado en un GET posterior.
- Escenario negativo: cuerpo sin campos obligatorios (500 del servicio).

## [0.2.0] - 2026-12-01
### Agregado
- `auth.feature`: token valido y credenciales invalidas (`Bad credentials`) con Scenario Outline.
- `get-booking.feature`: listado, filtro por `firstname`, filtro sin resultados, consulta por id y 404.
- Validacion de estructura con schemas fuzzy (`#number`, `#string`, `#regex`).
### Corregido
- `DataGenerator`: se elimina el uso de una API de Datafaker en desuso.

## [0.1.0] - 2026-12-01
### Agregado
- Proyecto Gradle 9.3.1 (wrapper, DSL Groovy) con toolchain Java 21 (Corretto).
- Dependencias: Karate 1.5.2, JUnit 5 y Datafaker 3.0.0.
- Runner paralelo JUnit 5 `RestfulBookerTest` y `karate-config.js` por entorno.
- Helper `DataGenerator` (datos aleatorios), features reutilizables `@ignore`, schemas y plantilla de reserva.
