import json
import pyodbc
from datetime import date, datetime
from decimal import Decimal


SERVER = ""
DATABASE = "GestionTransporteILDB"
UID = ""
PWD = ""


def conectar_bd():
    conn = pyodbc.connect(
        "Driver={ODBC Driver 18 for SQL Server};"
        f"Server={SERVER};"
        f"Database={DATABASE};"
        f"UID={UID};"
        f"PWD={PWD};"
        "Encrypt=yes;"
        "TrustServerCertificate=yes;"
        "Connection Timeout=30;"
    )
    return conn


def convertir_json(valor):
    if isinstance(valor, (datetime, date)):
        return valor.isoformat()

    if isinstance(valor, Decimal):
        return float(valor)

    return str(valor)


def filas_a_diccionario(cursor):
    if cursor.description is None:
        return []

    columnas = [columna[0] for columna in cursor.description]
    data = []

    for fila in cursor.fetchall():
        data.append(dict(zip(columnas, fila)))

    return data


def limpiar_respuesta(data):
    return json.loads(json.dumps(data, default=convertir_json, ensure_ascii=False))


def lambda_handler(event, context):
    conn = None

    try:
        id_servicio = event.get("id_servicio")
        id_estado_nuevo = event.get("id_estado_nuevo")
        id_usuario_registro = event.get("id_usuario_registro")
        comentario = event.get("comentario")

        if not id_servicio or not id_estado_nuevo or not id_usuario_registro:
            return {
                "success": False,
                "message": "Debe enviar id_servicio, id_estado_nuevo e id_usuario_registro."
            }

        conn = conectar_bd()
        cursor = conn.cursor()

        cursor.execute(
            "{CALL dbo.usp_servicio_actualizar_estado (?, ?, ?, ?)}",
            int(id_servicio),
            int(id_estado_nuevo),
            int(id_usuario_registro),
            comentario
        )

        data = filas_a_diccionario(cursor)
        conn.commit()

        mensaje = "Proceso ejecutado correctamente."

        if len(data) > 0 and data[0].get("mensaje"):
            mensaje = data[0].get("mensaje")

        return limpiar_respuesta({
            "success": True,
            "message": mensaje,
            "data": data
        })

    except Exception as e:
        if conn:
            conn.rollback()

        return {
            "success": False,
            "message": "Error al actualizar el estado del servicio.",
            "error": str(e)
        }

    finally:
        if conn:
            conn.close()