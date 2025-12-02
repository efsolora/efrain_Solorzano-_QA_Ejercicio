## A. Análisis de requerimientos

Antes de definir pruebas, hay varios puntos que necesito aclarar porque afectan directamente cómo validar la confirmación de turnos. Esto es lo que entiendo hasta ahora:

- Supuestos del modelo de shift:

    Un turno tiene campos básicos como:

        id

        status (Created, Open, Closed, etc.)

        driverId

        startTime, endTime

        location

        createdBy

    Y el endpoint POST /shifts/{id}/confirm debería cambiar el estado a Confirmed y devolver un confirmedAt.

- Dudas que necesito confirmar con el equipo:

    ¿GET /shifts devuelve todos los turnos del conductor o aplica algún filtro interno?

    ¿Qué tipo de autenticación usa exactamente el endpoint? (JWT asumo).

    ¿Qué estados son confirmables realmente? (Created/Open).

    ¿Qué estructura exacta devuelve el backend al confirmar?

    ¿Qué error devuelve si el turno ya está confirmado?

    ¿Cómo maneja el backend los conflictos si dos personas intentan confirmar el turno al mismo tiempo?

    ¿La zona horaria la maneja el backend o la ajusta el cliente?

- Riesgos detectados:

    Permitir confirmar sin permisos correctos.

    Conflictos de concurrencia.

    Transiciones inválidas de estado.

    Bugs por mala gestión de zonas horarias.

    Falta de idempotencia: confirmar dos veces podría generar estados inconsistentes.

## B. Diseño de pruebas manuales

Los casos de prueba positivos, negativos y edge están documentados en el archivo
features/casos_de_prueba.feature utilizando lenguaje Gherkin.

Los puntos listados a continuación representan únicamente los flujos principales a considerar, no el detalle completo de cada caso de prueba.

- Casos funcionales principales

    Obtener turnos.

    Confirmar turno pendiente (happy path).

    Validar que las acciones disponibles dependen del estado.

    Filtrar turnos por fecha/centro.

- Casos negativos importantes

    Confirmar sin autenticación (401).

    Confirmar turno inexistente (404).

    Confirmar turno ya confirmado (409).

    ID malformado (400).

    Confirmar un turno en estado inválido.

- Regresión mínima

    Dashboard.

    Notificaciones.

    Roles/permisos.

    Creación/edición de turnos.

    Calendario.

## C. Pruebas de API (POST /shifts/{shiftId}/confirm)

1. Confirmación exitosa

    Method: POST
    Endpoint: /shifts/123/confirm
    Headers:

    Authorization: Bearer {{token}}

    Content-Type: application/json

    Body: {}
    Expected Status: 200
    Expected Response (alto nivel):

    id: 123

    status: "Confirmed"

    confirmedAt: timestamp ISO

    driverId: presente

    No campos de error

2. Sin autenticación

    Method: POST
    Endpoint: /shifts/123/confirm
    Headers:

    Sin header Authorization

    Content-Type: application/json

    Body: {}

    Expected Status: 401 Unauthorized

    Expected Response (alto nivel):

    {
    "error": "Unauthorized",
    "message": "Missing or invalid token"
    }


    No cambio de estado

    No campos adicionales sensibles

3. Permiso insuficiente

    Caso típico: el token pertenece a un usuario que no es el conductor asignado, o no tiene rol necesario.

    Method: POST
    Endpoint: /shifts/123/confirm
    Headers:

    Authorization: Bearer {{token_usuario_sin_permiso}}

    Content-Type: application/json

    Body: {}

    Expected Status:

    403 Forbidden o

    404 Not Found (si el backend oculta recursos cuando no hay permisos)

    Expected Response (alto nivel):
    Para 403:

    {
    "error": "Forbidden",
    "message": "User does not have permission to confirm this shift"
    }


    Para 404:

    {
    "error": "Not Found",
    "message": "Shift not found or not accessible"
    }

4. Turno inexistente

    Method: POST
    Endpoint: /shifts/99999/confirm
    Headers:

    Authorization: Bearer {{token}}

    Content-Type: application/json

    Body: {}

    Expected Status: 404 Not Found

    Expected Response (alto nivel):

    {
    "error": "Not Found",
    "message": "Shift does not exist"
    }


    Checks adicionales:

    No se crea el turno por accidente

    No cambia nada en base de datos

5. Turno ya confirmado (conflicto)

    Method: POST
    Endpoint: /shifts/123/confirm
    Headers:

    Authorization: Bearer {{token}}

    Content-Type: application/json

    Precondición (setup):

    El turno 123 ya tiene estado "Confirmed" en base de datos

    Body: {}

    Expected Status: 409 Conflict

    Expected Response (alto nivel):

    {
    "error": "Conflict",
    "message": "Shift already confirmed",
    "status": "Confirmed",
    "confirmedAt": "2025-01-01T12:00:00Z"
    }


    Checks adicionales:

    No se sobreescribe confirmedAt

    No cambia el estado

## D. Estrategia de automatización

### Qué automatizar primero
- API tests para confirmación y listado de turnos
- UI smoke tests (listar → confirmar)

### Capas
- Unit tests
- API tests 
- UI E2E

### Herramientas
- Playwright (API + UI)

### CI/CD
- Pull Requests

    Unit tests

    API smoke
    Bloquea merge: sí.

- Rama main

    API suite completa

    UI smoke
    Bloquea deploy: sí.

- Antes del deploy (staging)

    API smoke en ambiente real
    Si falla: no se despliega.

- Nightly

    Regresión completa (API + UI + checks ligeros de performance)
    No bloquea, pero genera alertas.

- Reportes

    Dashboard del CI

    Slack/Teams

    Allure para histórico y tendencias

## E. Test automatizado

- El ejemplo de test automatizado está en la carpeta `tests/confirm_shift.spec.ts`