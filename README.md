# SoundStream - Fase 4 Proyecto Integrador

Plataforma de streaming de musica construida sobre la base de datos real de la
Fase 3 (`SoundStreamDB` en SQL Server). Backend Django, frontend HTML/CSS/JS
con animaciones de scroll, fotos y portadas reales descargadas desde la API
publica de Deezer, y preview de audio de 30s para cada cancion.

**Materia:** ITIZ-2201 Base de Datos II - Fase 4.

---

## Stack

- **Backend**: Python 3.12, Django 5, mssql-django 1.7+, pyodbc
- **Base de datos**: SQL Server (esquemas `Catalogo` y `Operacion` de Fase 3)
- **Frontend**: HTML, CSS y JavaScript vanilla (sin librerias externas)
- **API externa**: Deezer publica (sin API key) para fotos, portadas y previews

---

## Requisitos previos

- **Python 3.12** (3.11 tambien funciona).
- **SQL Server** con la base `SoundStreamDB` ya creada (la de Fase 3).
- **ODBC Driver 17 o 18 for SQL Server** instalado.
- Internet (para cargar fotos/portadas/audio desde Deezer).

---

## Instalacion

### 1. Clonar y crear el entorno

```powershell
git clone https://github.com/Sthefanoz/soundstream-fase4.git
cd soundstream-fase4
py -3.12 -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r soundstream\requirements.txt
```

### 2. Aplicar los cambios de base de datos

El archivo `cambios_bd.sql` (en la raiz) agrega columnas necesarias para la
Fase 4 (`rol`, `foto`, `portada`, `preview`), inserta dos canciones de prueba
y marca al administrador.

```powershell
sqlcmd -S "localhost\SQLEXPRESS" -E -C -d SoundStreamDB -i cambios_bd.sql
```

Cambia `localhost\SQLEXPRESS` por **tu** instancia.

### 3. Configurar la conexion a la BD (archivo JSON, sin credenciales en el codigo)

Por seguridad, los datos de conexion **no** van en `settings.py`: se leen de un
archivo JSON externo que **no se versiona** (`db_config.json`, ignorado en
`.gitignore`). Copia la plantilla y ajusta tus datos:

```powershell
cd soundstream
copy db_config.example.json db_config.json   # luego edita db_config.json
```

Ejemplos de `db_config.json`:

```jsonc
// Autenticacion de Windows (SQL Server Express):
{
  "ENGINE": "mssql",
  "NAME": "SoundStreamDB",
  "HOST": "localhost\\SQLEXPRESS",
  "OPTIONS": {
    "driver": "ODBC Driver 17 for SQL Server",
    "trusted_connection": "yes",
    "extra_params": "TrustServerCertificate=yes;"
  }
}

// LocalDB con login SQL:
{
  "ENGINE": "mssql",
  "NAME": "SoundStreamDB",
  "HOST": "(localdb)\\MSSQLLocalDB",
  "USER": "tu_login",
  "PASSWORD": "tu_password",
  "OPTIONS": {
    "driver": "ODBC Driver 17 for SQL Server",
    "extra_params": "TrustServerCertificate=yes;"
  }
}
```

La ruta del archivo se puede sobreescribir con la variable de entorno
`SOUNDSTREAM_DB_CONFIG`.

### 4. Crear los objetos programables (stored procedures)

Todas las escrituras de la app (INSERT/UPDATE/DELETE) pasan por procedimientos
almacenados. Aplica el script (desde la raiz del repo):

```powershell
sqlcmd -S "localhost\SQLEXPRESS" -E -C -d SoundStreamDB -i objetos_programables.sql
```

### 5. Migrar y rellenar contenido (imagenes y audio)

```powershell
cd soundstream
python manage.py migrate                # crea las tablas de sesiones de Django
python manage.py fotos_artistas         # baja fotos de artistas desde Deezer
python manage.py portadas_albumes       # baja portadas de albumes
python manage.py previews_canciones     # baja previews + corrige duraciones
```

### 6. Arrancar

```powershell
python manage.py runserver
```

Abre `http://127.0.0.1:8000/`.

---

## Login de prueba

- **Administrador** (acceso al panel de gestion del catalogo):
  - email: `sthefanozambrano1@gmail.com`
  - password: `1706895503Sm.`

- **Usuarios normales** (datos reales de Fase 3 con contrasena demo):
  - email: `michelle.altamirano1@email.com` / password `pass001`
  - email: `josue.chiriboga2@email.com` / password `pass002`
  - email: `camila.simbana3@email.com` / password `pass003`
  - ...y asi el resto: cada usuario `i` usa la contrasena `passNNN` con su
    `idUsuario`.

Si vas a ser admin en tu propia BD, ejecuta:

```sql
UPDATE Operacion.Usuario SET rol='admin' WHERE email='tu_correo@email.com';
```

---

## Funcionalidades

| Pagina                       | Descripcion |
|------------------------------|-------------|
| `/`                          | Hero animado, top canciones (con play) y top artistas |
| `/catalogo/`                 | Buscador de canciones (titulo / artista / album) |
| `/artistas/`                 | Grilla con buscador en vivo |
| `/albumes/`                  | Grilla con buscador en vivo |
| `/usuarios/playlists/publicas/` | Playlists publicas con buscador en vivo |
| `/usuarios/playlists/mias/`  | Mis playlists (requiere login) - CRUD completo |
| `/usuarios/playlists/<id>/`  | Detalle: agregar/quitar canciones con buscador |
| `/suscripciones/`            | Planes (Free, Premium, Familiar) |
| `/suscripciones/contratar/X/`| Pago simulado con validacion de tarjeta (Luhn + MM/AA + CVV) |
| `/operacion/historial/`      | Historial de reproducciones y pagos |
| `/operacion/regalias/`       | Reporte de regalias por artista |
| `/catalogo/gestion/`         | Panel admin: CRUD de Artistas, Albumes y Canciones |
| `/reportes/`                 | Modulo de reportes (admin): top canciones/artistas, ingresos por plan, regalias, reproducciones por pais, suscripciones |

---

## Tarjeta de prueba para el pago

- Numero: `4242 4242 4242 4242`
- Vence: `12/30`
- CVV: `123`

---

## Comandos utiles

Dentro de `soundstream/` con el venv activado:

```powershell
python manage.py check                  # valida la configuracion
python manage.py runserver              # arranca el servidor
python manage.py migrate                # aplica migraciones de Django
python manage.py fotos_artistas         # baja/actualiza fotos
python manage.py portadas_albumes       # baja/actualiza portadas
python manage.py previews_canciones     # baja/actualiza previews + duracion
```

Cada comando acepta `--solo-vacias` para procesar solo los registros que aun
no tienen dato.

---

## Arquitectura y seguridad (Fase 4)

- **Conexion a la BD via JSON externo** (`db_config.json`): las credenciales no
  estan en el codigo ni en el control de versiones.
- **Objetos programables**: todas las escrituras (INSERT/UPDATE/DELETE) se hacen
  invocando *stored procedures* (`objetos_programables.sql`), no SQL incrustado.
  El helper `apps/common/db.py` los ejecuta con parametros (evita inyeccion).
- **Modulo de Reportes** (`apps/reportes`): consultas analiticas de solo lectura,
  accesibles solo para administradores.
- **Reproductor persistente**: barra inferior con la cancion en curso, control
  de play/pausa, barra de progreso y preview de Deezer siempre fresca.

## Notas

- Las **fotos, portadas y audio** se sirven desde el CDN de Deezer; sin
  internet se ven los emojis de respaldo y los botones de play no suenan.
- La **preview de audio** se resuelve en vivo contra Deezer al dar play (las
  URLs caducan), de modo que las canciones siempre se puedan reproducir.
- El **pago es simulado**: los datos de tarjeta solo se validan, **no se
  guardan**. Solo se guarda el metodo de pago en `Operacion.Pago`.
- Las contrasenas de `Operacion.Usuario` estan en **texto plano** porque asi
  estaban en los datos de Fase 3; la app respeta ese formato.
