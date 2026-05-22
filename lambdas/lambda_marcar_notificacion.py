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
        id_notificacion = event.get("id_notificacion")
        id_usuario = event.get("id_usuario")

        if not id_notificacion or not id_usuario:
            return {
                "success": False,
                "message": "Debe enviar id_notificacion e id_usuario."
            }

        conn = conectar_bd()
        cursor = conn.cursor()

        cursor.execute(
            "{CALL dbo.usp_notificacion_marcar_leida (?, ?)}",
            int(id_notificacion),
            int(id_usuario)
        )

        data = filas_a_diccionario(cursor)
        conn.commit()

        return limpiar_respuesta({
            "success": True,
            "message": "Notificación marcada como leída.",
            "data": data
        })

    except Exception as e:
        if conn:
            conn.rollback()

        return {
            "success": False,
            "message": "Error al marcar la notificación como leída.",
            "error": str(e)
        }

    finally:
        if conn:
            conn.close()