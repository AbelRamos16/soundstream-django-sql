"""
Invocacion de objetos programables (stored procedures) de SQL Server.

Por seguridad, todas las escrituras de la aplicacion (INSERT/UPDATE/DELETE)
pasan por procedimientos almacenados en lugar de SQL incrustado. Estos helpers
los ejecutan con parametros (que el driver escapa, evitando inyeccion SQL)
usando la conexion configurada de Django.

Los procedimientos estan definidos en el script raiz `objetos_programables.sql`.
"""

from django.db import connection


def _exec(cursor, nombre, params):
    marcadores = ', '.join(['%s'] * len(params))
    sql = f'EXEC {nombre} {marcadores}'.strip()
    cursor.execute(sql, list(params))


def sp_exec(nombre, params=()):
    """Ejecuta un procedimiento sin valor de retorno (UPDATE/DELETE/INSERT)."""
    with connection.cursor() as cursor:
        _exec(cursor, nombre, params)


def sp_scalar(nombre, params=()):
    """Ejecuta un procedimiento que termina con un SELECT y devuelve su primera
    celda. Se usa para recuperar el ID recien insertado (SCOPE_IDENTITY)."""
    with connection.cursor() as cursor:
        _exec(cursor, nombre, params)
        fila = cursor.fetchone()
        return fila[0] if fila else None
