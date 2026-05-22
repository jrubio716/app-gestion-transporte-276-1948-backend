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
        correo = event.get("correo")
        password = event.get("password")

        if not correo or not password:
            return {
                "success": False,
                "message": "Debe enviar correo y password."
            }

        conn = conectar_bd()
        cursor = conn.cursor()

        cursor.execute(
            "{CALL dbo.usp_usuario_login (?, ?)}",
            correo,
            password
        )

        data = filas_a_diccionario(cursor)

        if len(data) == 0:
            return {
                "success": False,
                "message": "Credenciales incorrectas.",
                "data": None
            }

        return limpiar_respuesta({
            "success": True,
            "data": data[0]
        })

    except Exception as e:
        return {
            "success": False,
            "message": "Error al iniciar sesión.",
            "error": str(e)
        }

    finally:
        if conn:
            conn.close()