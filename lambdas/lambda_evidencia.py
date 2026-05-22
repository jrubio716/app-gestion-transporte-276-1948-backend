import json
import pyodbc
import boto3
import base64
from datetime import date, datetime
from decimal import Decimal


SERVER = ""
DATABASE = "GestionTransporteILDB"
UID = ""
PWD = ""

BUCKET_NAME = "gestion-transporte-evidencias"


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


def obtener_codigo_servicio(cursor, id_servicio):
    cursor.execute(
        "select codigo_servicio from dbo.servicio_transporte where id_servicio = ?",
        int(id_servicio)
    )

    fila = cursor.fetchone()

    if fila is None:
        return None

    return fila[0]


def lambda_handler(event, context):
    conn = None

    try:
        id_servicio = event.get("id_servicio")
        descripcion = event.get("descripcion")
        nombre_archivo = event.get("nombre_archivo")
        content_type = event.get("content_type")
        imagen_base64 = event.get("imagen_base64")
        id_usuario_registro = event.get("id_usuario_registro")

        if not id_servicio:
            return {
                "success": False,
                "message": "Debe enviar id_servicio."
            }

        if not nombre_archivo:
            return {
                "success": False,
                "message": "Debe enviar nombre_archivo."
            }

        if not imagen_base64:
            return {
                "success": False,
                "message": "Debe enviar la imagen."
            }

        if not id_usuario_registro:
            return {
                "success": False,
                "message": "Debe enviar id_usuario_registro."
            }

        if not content_type:
            content_type = "image/jpeg"

        if not descripcion:
            descripcion = "Sin observaciones"

        conn = conectar_bd()
        cursor = conn.cursor()

        codigo_servicio = obtener_codigo_servicio(cursor, id_servicio)

        if not codigo_servicio:
            return {
                "success": False,
                "message": "No se encontró el servicio."
            }

        imagen_bytes = base64.b64decode(imagen_base64)

        s3_key = f"servicios/{codigo_servicio}/{nombre_archivo}"

        s3 = boto3.client("s3")
        s3.put_object(
            Bucket=BUCKET_NAME,
            Key=s3_key,
            Body=imagen_bytes,
            ContentType=content_type
        )

        ruta_s3 = f"https://{BUCKET_NAME}.s3.us-east-1.amazonaws.com/{s3_key}"

        cursor.execute(
            "{CALL dbo.usp_evidencia_registrar (?, ?, ?, ?, ?, ?)}",
            int(id_servicio),
            descripcion,
            ruta_s3,
            nombre_archivo,
            content_type,
            int(id_usuario_registro)
        )

        data = filas_a_diccionario(cursor)

        return limpiar_respuesta({
            "success": True,
            "message": "Evidencia registrada correctamente.",
            "data": data
        })

    except Exception as e:
        return {
            "success": False,
            "message": "Error al registrar evidencia.",
            "error": str(e)
        }

    finally:
        if conn:
            conn.close()