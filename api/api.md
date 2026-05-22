# API Gestión Transporte IL

Documentación de endpoints para consumir la API del proyecto académico de gestión de transporte.

## Base URL

    https://k2k0walt10.execute-api.us-east-1.amazonaws.com/v1

## Arquitectura general

La aplicación móvil consume endpoints publicados en API Gateway. Cada endpoint invoca una Lambda en AWS, la Lambda ejecuta un Stored Procedure en Amazon RDS SQL Server y devuelve la respuesta en formato JSON.

Flujo general:

    App Android
        ↓
    API Gateway
        ↓
    AWS Lambda
        ↓
    Stored Procedures
        ↓
    Amazon RDS SQL Server

Para las evidencias:

    Imagen en Amazon S3
        ↓
    URL pública guardada en SQL Server
        ↓
    App Android muestra la imagen usando la URL

## Endpoints disponibles

| Método | Endpoint | Descripción |
|---|---|---|
| POST | `/login` | Inicia sesión del usuario |
| GET | `/perfil` | Obtiene el perfil de un usuario |
| GET | `/servicios-transportista` | Lista servicios asignados al transportista |
| GET | `/detalle-servicio` | Obtiene detalle, historial y evidencias del servicio |
| GET | `/jornada-resumen` | Obtiene resumen de jornada del transportista |
| GET | `/monitoreo` | Lista servicios para monitoreo del coordinador |
| GET | `/notificaciones` | Lista notificaciones de un usuario |
| POST | `/marcar-notificacion` | Marca una notificación como leída |
| POST | `/actualizar-estado` | Actualiza el estado de un servicio |
| POST | `/registrar-evidencia` | Registra evidencia asociada a un servicio |

---

# 1. Login

## POST /login

Permite validar las credenciales del usuario.

### URL

    POST https://k2k0walt10.execute-api.us-east-1.amazonaws.com/v1/login

### Headers

| Key | Value |
|---|---|
| Content-Type | application/json |

### Request body

    {
      "correo": "juan.perez@transportesandinos.com",
      "password": "123456"
    }

### Response ejemplo

    {
      "success": true,
      "data": {
        "id_usuario": 1,
        "nombre_completo": "Juan Pérez",
        "rol": "Transportista",
        "dni": "45678912",
        "empresa": "Transportes Andinos S.A.C.",
        "correo": "juan.perez@transportesandinos.com",
        "telefono": "987 654 321",
        "licencia": "A-IIIB"
      }
    }

### Notas

- El usuario transportista de prueba es:
  - correo: `juan.perez@transportesandinos.com`
  - password: `123456`
- El usuario coordinador de prueba es:
  - correo: `carla.mendoza@interlogistics.com.pe`
  - password: `123456`

---

# 2. Perfil de usuario

## GET /perfil

Obtiene la información del perfil de un usuario.

### URL

    GET https://k2k0walt10.execute-api.us-east-1.amazonaws.com/v1/perfil?id_usuario=1

### Query parameters

| Parámetro | Tipo | Obligatorio | Descripción |
|---|---|---|---|
| id_usuario | int | Sí | Identificador del usuario |

### Response ejemplo

    {
      "success": true,
      "data": {
        "id_usuario": 1,
        "nombre_completo": "Juan Pérez",
        "rol": "Transportista",
        "dni": "45678912",
        "empresa": "Transportes Andinos S.A.C.",
        "correo": "juan.perez@transportesandinos.com",
        "telefono": "987 654 321",
        "licencia": "A-IIIB"
      }
    }

---

# 3. Servicios del transportista

## GET /servicios-transportista

Lista los servicios asignados a un transportista. Puede filtrarse opcionalmente por fecha.

### URL sin fecha

    GET https://k2k0walt10.execute-api.us-east-1.amazonaws.com/v1/servicios-transportista?id_transportista=1

### URL con fecha

    GET https://k2k0walt10.execute-api.us-east-1.amazonaws.com/v1/servicios-transportista?id_transportista=1&fecha=2026-05-21

### Query parameters

| Parámetro | Tipo | Obligatorio | Descripción |
|---|---|---|---|
| id_transportista | int | Sí | Identificador del transportista |
| fecha | date | No | Fecha de programación del servicio en formato YYYY-MM-DD |

### Response ejemplo

    {
      "success": true,
      "total": 3,
      "data": [
        {
          "id_servicio": 1,
          "codigo_servicio": "SV-2026-001",
          "almacen": "Neptunia",
          "direccion_almacen": "Av. Argentina 1234, Callao",
          "cliente": "Comercial Andina S.A.C.",
          "direccion_cliente": "Av. Argentina 1234, Lima 01",
          "tipo_vehiculo": "Camión 3.5 ton",
          "placa": "BTA-452",
          "codigo_documento": "GU-2026-000123",
          "fecha_hora_programada": "2026-05-21T11:30:00",
          "id_estado": 3,
          "codigo_estado": "MERCHANDISE_PICKED_UP",
          "estado": "Mercadería retirada",
          "transportista": "Juan Pérez"
        }
      ]
    }

---

# 4. Detalle del servicio

## GET /detalle-servicio

Obtiene el detalle completo del servicio, incluyendo historial de cambios de estado y evidencias registradas.

### URL

    GET https://k2k0walt10.execute-api.us-east-1.amazonaws.com/v1/detalle-servicio?id_servicio=1

### Query parameters

| Parámetro | Tipo | Obligatorio | Descripción |
|---|---|---|---|
| id_servicio | int | Sí | Identificador del servicio |

### Response ejemplo

    {
      "success": true,
      "data": {
        "servicio": {
          "id_servicio": 1,
          "codigo_servicio": "SV-2026-001",
          "almacen": "Neptunia",
          "direccion_almacen": "Av. Argentina 1234, Callao",
          "cliente": "Comercial Andina S.A.C.",
          "direccion_cliente": "Av. Argentina 1234, Lima 01",
          "tipo_vehiculo": "Camión 3.5 ton",
          "placa": "BTA-452",
          "codigo_documento": "GU-2026-000123",
          "fecha_hora_programada": "2026-05-21T11:30:00",
          "id_estado": 3,
          "codigo_estado": "MERCHANDISE_PICKED_UP",
          "estado": "Mercadería retirada",
          "id_transportista": 1,
          "transportista": "Juan Pérez",
          "telefono_transportista": "987 654 321",
          "licencia": "A-IIIB",
          "id_coordinador": 2,
          "coordinador": "Carla Mendoza"
        },
        "historial": [
          {
            "id_historial": 2,
            "estado_anterior": "En camino al almacén",
            "estado_nuevo": "Mercadería retirada",
            "usuario_registro": "Juan Pérez",
            "comentario": "Prueba: mercadería retirada correctamente.",
            "fecha_registro": "2026-05-21T06:51:20"
          }
        ],
        "evidencias": [
          {
            "id_evidencia": 1,
            "descripcion": "Foto de entrega registrada desde S3.",
            "ruta_s3": "https://gestion-transporte-evidencias.s3.us-east-1.amazonaws.com/servicios/SV-2026-001/foto_001.jpg",
            "nombre_archivo": "foto_001.jpg",
            "content_type": "image/jpeg",
            "usuario_registro": "Juan Pérez",
            "fecha_registro": "2026-05-21T07:26:49"
          }
        ]
      }
    }

### Notas

- El campo `ruta_s3` contiene una URL pública de Amazon S3.
- La app Android puede usar esa URL para mostrar la imagen de evidencia.

---

# 5. Resumen de jornada

## GET /jornada-resumen

Obtiene un resumen de la jornada del transportista.

### URL

    GET https://k2k0walt10.execute-api.us-east-1.amazonaws.com/v1/jornada-resumen?id_transportista=1&fecha=2026-05-21

### Query parameters

| Parámetro | Tipo | Obligatorio | Descripción |
|---|---|---|---|
| id_transportista | int | Sí | Identificador del transportista |
| fecha | date | No | Fecha de la jornada en formato YYYY-MM-DD |

### Response ejemplo

    {
      "success": true,
      "data": {
        "total_servicios": 3,
        "servicios_completados": 0,
        "servicios_pendientes": 3,
        "primera_programacion": "2026-05-21T11:30:00",
        "ultima_programacion": "2026-05-21T16:00:00"
      }
    }

---

# 6. Monitoreo del coordinador

## GET /monitoreo

Lista los servicios para monitoreo del coordinador. Permite aplicar filtros por fecha, cliente, estado o transportista.

### URL sin filtros

    GET https://k2k0walt10.execute-api.us-east-1.amazonaws.com/v1/monitoreo

### URL con fecha

    GET https://k2k0walt10.execute-api.us-east-1.amazonaws.com/v1/monitoreo?fecha=2026-05-21

### URL con cliente

    GET https://k2k0walt10.execute-api.us-east-1.amazonaws.com/v1/monitoreo?fecha=2026-05-21&cliente=Andina

### URL con estado

    GET https://k2k0walt10.execute-api.us-east-1.amazonaws.com/v1/monitoreo?fecha=2026-05-21&id_estado=3

### Query parameters

| Parámetro | Tipo | Obligatorio | Descripción |
|---|---|---|---|
| fecha | date | No | Fecha programada del servicio |
| cliente | string | No | Texto parcial o completo del cliente |
| id_estado | int | No | Identificador del estado |
| id_transportista | int | No | Identificador del transportista |

### Estados disponibles

| id_estado | Estado |
|---|---|
| 1 | Asignado |
| 2 | En camino al almacén |
| 3 | Mercadería retirada |
| 4 | En ruta al cliente |
| 5 | Descargando / entregando |
| 6 | Entrega completada |

### Response ejemplo

    {
      "success": true,
      "total": 1,
      "data": [
        {
          "id_servicio": 1,
          "codigo_servicio": "SV-2026-001",
          "almacen": "Neptunia",
          "cliente": "Comercial Andina S.A.C.",
          "direccion_cliente": "Av. Argentina 1234, Lima 01",
          "tipo_vehiculo": "Camión 3.5 ton",
          "placa": "BTA-452",
          "codigo_documento": "GU-2026-000123",
          "fecha_hora_programada": "2026-05-21T11:30:00",
          "id_estado": 3,
          "estado": "Mercadería retirada",
          "id_transportista": 1,
          "transportista": "Juan Pérez"
        }
      ]
    }

---

# 7. Notificaciones

## GET /notificaciones

Lista las notificaciones de un usuario.

### URL todas las notificaciones

    GET https://k2k0walt10.execute-api.us-east-1.amazonaws.com/v1/notificaciones?id_usuario=1&solo_no_leidas=0

### URL solo no leídas

    GET https://k2k0walt10.execute-api.us-east-1.amazonaws.com/v1/notificaciones?id_usuario=1&solo_no_leidas=1

### Query parameters

| Parámetro | Tipo | Obligatorio | Descripción |
|---|---|---|---|
| id_usuario | int | Sí | Identificador del usuario |
| solo_no_leidas | int | No | 1 para traer solo no leídas, 0 para traer todas |

### Response ejemplo

    {
      "success": true,
      "total": 1,
      "data": [
        {
          "id_notificacion": 2,
          "id_usuario_destino": 1,
          "id_servicio": 3,
          "codigo_servicio": "SV-2026-003",
          "titulo": "Cambio de hora de retiro",
          "mensaje": "La hora de retiro del servicio ha cambiado.",
          "leido": false,
          "fecha_creacion": "2026-05-21T02:47:17",
          "fecha_lectura": null
        }
      ]
    }

---

# 8. Marcar notificación como leída

## POST /marcar-notificacion

Marca una notificación como leída para un usuario.

### URL

    POST https://k2k0walt10.execute-api.us-east-1.amazonaws.com/v1/marcar-notificacion

### Headers

| Key | Value |
|---|---|
| Content-Type | application/json |

### Request body

    {
      "id_notificacion": 2,
      "id_usuario": 1
    }

### Response ejemplo

    {
      "success": true,
      "message": "Notificación marcada como leída.",
      "data": [
        {
          "id_notificacion": 2,
          "id_usuario_destino": 1,
          "leido": true,
          "fecha_lectura": "2026-05-21T18:31:35"
        }
      ]
    }

---

# 9. Actualizar estado de servicio

## POST /actualizar-estado

Actualiza el estado de un servicio y registra el cambio en el historial.

### URL

    POST https://k2k0walt10.execute-api.us-east-1.amazonaws.com/v1/actualizar-estado

### Headers

| Key | Value |
|---|---|
| Content-Type | application/json |

### Request body

    {
      "id_servicio": 1,
      "id_estado_nuevo": 4,
      "id_usuario_registro": 1,
      "comentario": "El transportista inició ruta hacia el cliente."
    }

### Response ejemplo cuando actualiza correctamente

    {
      "success": true,
      "message": "Estado actualizado correctamente",
      "data": [
        {
          "id_servicio": 1,
          "codigo_servicio": "SV-2026-001",
          "estado_actual": "En ruta al cliente",
          "fecha_hora_programada": "2026-05-21T11:30:00",
          "estado_actualizado": true,
          "mensaje": "Estado actualizado correctamente"
        }
      ]
    }

### Response ejemplo cuando el servicio ya está en el mismo estado

    {
      "success": true,
      "message": "El servicio ya se encuentra en el estado indicado",
      "data": [
        {
          "id_servicio": 1,
          "codigo_servicio": "SV-2026-001",
          "estado_actual": "Mercadería retirada",
          "fecha_hora_programada": "2026-05-21T11:30:00",
          "estado_actualizado": false,
          "mensaje": "El servicio ya se encuentra en el estado indicado"
        }
      ]
    }

---

# 10. Registrar evidencia

## POST /registrar-evidencia

Registra una evidencia asociada a un servicio. La imagen se almacena en Amazon S3 y en la base de datos se guarda la URL pública.

### URL

    POST https://k2k0walt10.execute-api.us-east-1.amazonaws.com/v1/registrar-evidencia

### Headers

| Key | Value |
|---|---|
| Content-Type | application/json |

### Request body

    {
      "id_servicio": 1,
      "descripcion": "Foto de entrega registrada desde S3.",
      "ruta_s3": "https://gestion-transporte-evidencias.s3.us-east-1.amazonaws.com/servicios/SV-2026-001/foto_001.jpg",
      "nombre_archivo": "foto_001.jpg",
      "content_type": "image/jpeg",
      "id_usuario_registro": 1
    }

### Response ejemplo

    {
      "success": true,
      "message": "Evidencia registrada correctamente.",
      "data": [
        {
          "id_evidencia": 2,
          "id_servicio": 1,
          "descripcion": "Foto de entrega registrada desde API Gateway.",
          "ruta_s3": "https://gestion-transporte-evidencias.s3.us-east-1.amazonaws.com/servicios/SV-2026-001/foto_001.jpg",
          "nombre_archivo": "foto_001.jpg",
          "content_type": "image/jpeg",
          "usuario_registro": "Juan Pérez",
          "fecha_registro": "2026-05-21T18:40:00"
        }
      ]
    }

---

# Usuarios de prueba

## Transportista

| Campo | Valor |
|---|---|
| correo | juan.perez@transportesandinos.com |
| password | 123456 |
| id_usuario | 1 |
| rol | Transportista |

## Coordinador

| Campo | Valor |
|---|---|
| correo | carla.mendoza@interlogistics.com.pe |
| password | 123456 |
| id_usuario | 2 |
| rol | Coordinador |

---

# Datos de prueba principales

| Entidad | Valor |
|---|---|
| id_transportista | 1 |
| id_coordinador | 2 |
| id_servicio prueba | 1 |
| código servicio | SV-2026-001 |
| fecha de servicios demo | 2026-05-21 |
| bucket S3 | gestion-transporte-evidencias |

---

# Consideraciones para Android

## Base URL para Retrofit o cliente HTTP

    https://k2k0walt10.execute-api.us-east-1.amazonaws.com/v1/

## Uso de métodos

| Tipo de operación | Método HTTP |
|---|---|
| Consultas | GET |
| Login | POST |
| Actualizaciones | POST |
| Registros | POST |

## Imagen de evidencia

El campo `ruta_s3` contiene una URL pública de S3. La app puede usar esa URL directamente para mostrar la imagen.

Ejemplo conceptual en Android:

    imageView.load(evidencia.ruta_s3)

O si se usa Jetpack Compose con Coil:

    AsyncImage(
        model = evidencia.ruta_s3,
        contentDescription = "Evidencia del servicio"
    )

---

# Notas técnicas

- La API fue creada en Amazon API Gateway.
- Los métodos GET reciben parámetros por query string.
- Los métodos POST reciben datos en formato JSON.
- Las Lambdas consumen Stored Procedures en Amazon RDS SQL Server.
- Las evidencias se almacenan en Amazon S3 y la base de datos guarda la URL pública.
- Los métodos OPTIONS fueron generados para soporte CORS.
- Para Android nativo, CORS no suele ser crítico, pero no afecta dejarlo configurado.

---

# Resumen de pruebas rápidas

## Login

    POST /login

Body:

    {
      "correo": "juan.perez@transportesandinos.com",
      "password": "123456"
    }

## Perfil

    GET /perfil?id_usuario=1

## Servicios transportista

    GET /servicios-transportista?id_transportista=1

## Detalle servicio

    GET /detalle-servicio?id_servicio=1

## Jornada resumen

    GET /jornada-resumen?id_transportista=1&fecha=2026-05-21

## Monitoreo

    GET /monitoreo?fecha=2026-05-21

## Notificaciones

    GET /notificaciones?id_usuario=1&solo_no_leidas=0

## Marcar notificación

    POST /marcar-notificacion

Body:

    {
      "id_notificacion": 2,
      "id_usuario": 1
    }

## Actualizar estado

    POST /actualizar-estado

Body:

    {
      "id_servicio": 1,
      "id_estado_nuevo": 4,
      "id_usuario_registro": 1,
      "comentario": "El transportista inició ruta hacia el cliente."
    }

## Registrar evidencia

    POST /registrar-evidencia

Body:

    {
      "id_servicio": 1,
      "descripcion": "Foto de entrega registrada desde S3.",
      "ruta_s3": "https://gestion-transporte-evidencias.s3.us-east-1.amazonaws.com/servicios/SV-2026-001/foto_001.jpg",
      "nombre_archivo": "foto_001.jpg",
      "content_type": "image/jpeg",
      "id_usuario_registro": 1
    }