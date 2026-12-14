@auth @security
Feature: Seguridad - POST /auth con entradas maliciosas y endpoints protegidos

  Background:
    * url baseUrl

  @regression
  Scenario Outline: POST /auth con entrada maliciosa no emite token - <caso>
    # Los payloads viven en data/auth-payloads.json (permite tipos distintos de texto: numero, null, arreglo, objeto).
    * def largo = function(v){ return v == '<texto de 5000 caracteres>' ? new Array(5001).join('A') : v }
    * def cuerpo = { username: '#(largo(usuario))', password: '#(largo(clave))' }
    # '#(...)' evalua a null/numero/objeto sin convertirlo en texto, asi se conserva el tipo original
    Given path 'auth'
    And request cuerpo
    When method post
    Then assert responseStatus < 500
    And status 200
    And match header Content-Type contains 'application/json'
    And match response == { reason: 'Bad credentials' }
    And match response !contains { token: '#notnull' }

    Examples:
      | read('classpath:data/auth-payloads.json') |

  @regression
  Scenario: POST /auth con JSON mal formado responde 400 y no 5xx
    Given path 'auth'
    And header Content-Type = 'application/json'
    And request '{"username": "admin", "password": '
    When method post
    Then assert responseStatus < 500
    And status 400
    And match responseHeaders['Content-Type'][0] contains 'text/plain'
    And match response !contains 'token'

  @regression
  Scenario: POST /auth con cuerpo de 200 KB es rechazado con 413 y no 5xx
    * def enorme = new Array(200001).join('A')
    Given path 'auth'
    And request { username: '#(enorme)', password: 'x' }
    When method post
    Then assert responseStatus < 500
    And status 413

  @regression
  Scenario: POST /auth sin cuerpo no emite token
    Given path 'auth'
    And request {}
    When method post
    Then assert responseStatus < 500
    And status 200
    And match response == { reason: 'Bad credentials' }

  @regression
  Scenario: POST /auth con credenciales validas mas campos extra con inyeccion sigue emitiendo un token normal
    Given path 'auth'
    And request { username: '#(credentials.username)', password: '#(credentials.password)', extra: "' OR 1=1 --" }
    When method post
    Then status 200
    And match response == { token: '#regex [a-z0-9]{10,}' }

  @regression
  Scenario Outline: Endpoint protegido rechaza con 403 un token con carga maliciosa - <metodo> con <caso>
    * def reserva = call read('classpath:co/com/choucair/restfulbooker/common/create-booking.feature')
    * def id = reserva.bookingId
    Given path 'booking', id
    And header Cookie = 'token=' + <token>
    And request { firstname: 'Hackeado', lastname: 'Hackeado', totalprice: 1, depositpaid: false, bookingdates: { checkin: '2030-01-01', checkout: '2030-01-02' } }
    When method <metodo>
    Then status 403
    # La reserva no se modifico ni se elimino
    Given path 'booking', id
    And header Accept = 'application/json'
    When method get
    Then status 200
    And match response == reserva.created

    Examples:
      | metodo | caso           | token                           |
      | put    | inyeccion SQL  | "' OR 1=1 --"                   |
      | patch  | inyeccion SQL  | "' OR 1=1 --"                   |
      | delete | inyeccion SQL  | "' OR 1=1 --"                   |
      | put    | comentario SQL | "admin'--"                      |
      | delete | XSS            | "<script>alert(1)</script>"     |
      | patch  | token vacio    | ""                              |

  @regression
  Scenario Outline: Endpoint protegido rechaza con 403 una cabecera Authorization invalida - <esquema>
    * def reserva = call read('classpath:co/com/choucair/restfulbooker/common/create-booking.feature')
    Given path 'booking', reserva.bookingId
    And header Authorization = '<valor>'
    When method delete
    Then status 403
    Given path 'booking', reserva.bookingId
    When method get
    Then status 200

    Examples:
      | esquema                       | valor                          |
      | Basic con credenciales falsas | Basic aW52YWxpZG86aW52YWxpZG8= |
      | Bearer inventado              | Bearer abc.def.ghi             |

  @regression
  Scenario: Identificador con inyeccion no expone otras reservas ni provoca errores del servidor
    # El servicio solo toma el numero inicial del id: "<id>' OR '1'='1" devuelve unicamente esa reserva.
    # Se crea una reserva propia para no depender del estado del servicio publico compartido.
    * def reserva = call read('classpath:co/com/choucair/restfulbooker/common/create-booking.feature')
    Given url baseUrl
    And path 'booking', reserva.bookingId + "' OR '1'='1"
    And header Accept = 'application/json'
    When method get
    Then assert responseStatus < 500
    And status 200
    And match response == reserva.created
    # Con un id inexistente o no numerico la inyeccion no devuelve datos
    Given path 'booking', "999999999' OR '1'='1"
    And header Accept = 'application/json'
    When method get
    Then status 404
    Given path 'booking', "abc' OR '1'='1"
    And header Accept = 'application/json'
    When method get
    Then status 404

  @regression
  Scenario: La API devuelve JSON y el texto XSS tal cual en firstname (no sanitiza)
    # Hallazgo documentado: la API almacena y devuelve el payload sin escapar. El riesgo es de los clientes que renderizan HTML.
    * def xss = "<script>alert('xss')</script>"
    * def bookingData = { firstname: '#(xss)', lastname: '<img src=x onerror=alert(1)>', totalprice: 150, depositpaid: true, bookingdates: { checkin: '2030-02-01', checkout: '2030-02-05' }, additionalneeds: 'None' }
    * def reserva = call read('classpath:co/com/choucair/restfulbooker/common/create-booking.feature') { bookingData: '#(bookingData)' }
    # Respuesta de la creacion
    * match reserva.created.firstname == xss
    Given url baseUrl
    And path 'booking', reserva.bookingId
    And header Accept = 'application/json'
    When method get
    Then status 200
    And match responseHeaders['Content-Type'][0] contains 'application/json'
    And match responseHeaders['Content-Type'][0] !contains 'text/html'
    And match response.firstname == xss
    And match response.lastname == '<img src=x onerror=alert(1)>'
    # Incluso pidiendo HTML la API no cambia a text/html
    Given path 'booking', reserva.bookingId
    And header Accept = 'text/html'
    When method get
    Then assert responseStatus < 500
    And match responseHeaders['Content-Type'][0] !contains 'text/html'
