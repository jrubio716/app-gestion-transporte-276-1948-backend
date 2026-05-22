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
        "Connection Timeout=30;",
        autocommit=True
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
        id_usuario = event.get("id_usuario")
        solo_no_leidas = event.get("solo_no_leidas", 0)

        if solo_no_leidas == "":
            solo_no_leidas = 0

        if not id_usuario:
            return {
                "success": False,
                "message": "Debe enviar id_usuario."
            }

        conn = conectar_bd()
        cursor = conn.cursor()

        cursor.execute(
            "{CALL dbo.usp_notificacion_listar (?, ?)}",
            int(id_usuario),
            int(solo_no_leidas)
        )

        data = filas_a_diccionario(cursor)

        return limpiar_respuesta({
            "success": True,
            "total": len(data),
            "data": data
        })

    except Exception as e:
        return {
            "success": False,
            "message": "Error al listar notificaciones.",
            "error": str(e)
        }

    finally:
        if conn:
            conn.close()