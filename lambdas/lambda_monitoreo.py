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


def limpiar_parametro(valor):
    if valor == "":
        return None
    return valor


def lambda_handler(event, context):
    conn = None

    try:
        id_estado = limpiar_parametro(event.get("id_estado"))
        cliente = limpiar_parametro(event.get("cliente"))
        id_transportista = limpiar_parametro(event.get("id_transportista"))
        fecha = limpiar_parametro(event.get("fecha"))

        if id_estado is not None:
            id_estado = int(id_estado)

        if id_transportista is not None:
            id_transportista = int(id_transportista)

        conn = conectar_bd()
        cursor = conn.cursor()

        cursor.execute(
            "{CALL dbo.usp_servicio_monitorear_coordinador (?, ?, ?, ?)}",
            id_estado,
            cliente,
            id_transportista,
            fecha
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
            "message": "Error al obtener el monitoreo de servicios.",
            "error": str(e)
        }

    finally:
        if conn:
            conn.close()