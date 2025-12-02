Feature: Turnos - Listar y Confirmar

  Background:
    Given the system has test data for shifts
    And the user has valid authentication credentials

  # Listar turnos
  Scenario: El usuario visualiza la lista de turnos disponibles
    Given el usuario está autenticado correctamente
    When realiza una solicitud GET a "/shifts"
    Then la respuesta debe tener el código 200
    And el sistema debe retornar una lista de turnos
    And cada turno debe incluir los campos "id", "fecha", "centroDistribucion", "paquetes", "conductores", "estado"

  Scenario: No existen turnos disponibles
    Given el usuario está autenticado correctamente
    And no hay turnos registrados
    When realiza una solicitud GET a "/shifts"
    Then la respuesta debe tener el código 200
    And el sistema debe retornar una lista vacía
    And el mensaje "No hay turnos disponibles" debe mostrarse en UI

  Scenario: Validar que la fecha/hora se muestre según el timezone del centro de acopio
    Given existen turnos en distintos centros de acopio y países
    When el usuario consulta la lista con GET "/shifts"
    Then cada turno debe mostrar la fecha y hora ajustada al huso horario del país del centro de acopio asociado

  # Confirmar turno
  Scenario: Un turno en estado Created es confirmado correctamente
    Given existe un turno con ID "123" en estado "Created"
    And el usuario está autenticado correctamente
    When realiza una solicitud POST a "/shifts/123/confirm"
    Then la respuesta debe tener el código 200
    And el estado del turno debe cambiar a "Confirmed"
    And la respuesta debe incluir el mensaje "Turno confirmado correctamente"

  Scenario: Intentar confirmar un turno con ID inexistente
    Given el usuario está autenticado correctamente
    When realiza una solicitud POST a "/shifts/999/confirm"
    Then la respuesta debe tener el código 404
    And el cuerpo debe incluir el mensaje "Turno no encontrado"

  Scenario: Confirmar un turno que ya está Cancelado
    Given existe un turno con ID "45" en estado "Canceled"
    When se ejecuta POST "/shifts/45/confirm"
    Then la respuesta debe ser 400
    And la respuesta debe incluir "No es posible confirmar un turno en este estado"

  Scenario: Intentar confirmar un turno sin autenticación
    Given el usuario no envía token de autenticación
    When realiza POST "/shifts/123/confirm"
    Then la respuesta debe ser 401
    And el sistema debe indicar "Token inválido o expirado"

  Scenario: El usuario envía un shiftId no válido
    Given el usuario está autenticado correctamente
    When realiza POST "/shifts/abc/confirm"
    Then la respuesta debe ser 400
    And el mensaje debe ser "Identificador de turno inválido"

  Scenario: Confirmación en el borde del tiempo permitido
    Given existe un turno con ID "50" en estado "Created"
    And el turno está a segundos de cumplir la condición de cambio automático a Open
    When se envía POST "/shifts/50/confirm"
    Then la respuesta debe ser 200
    And el turno debe quedar en estado "Confirmed"

  Scenario: Dos usuarios intentan confirmar el mismo turno simultáneamente
    Given el turno 22 está en estado "Created"
    When dos solicitudes POST llegan al mismo tiempo a "/shifts/22/confirm"
    Then solo una debe responder 200
    And la otra debe responder 409
    And debe incluir "El turno ya fue confirmado por otro usuario"
