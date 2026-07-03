# 🗄️ Base de Datos - SoundStream

Este directorio contiene todos los scripts SQL utilizados para construir y configurar la base de datos del proyecto **SoundStream**, una plataforma web de streaming de música desarrollada con **Django** y **Microsoft SQL Server**.

---

# 📁 Contenido

| Archivo | Descripción |
|----------|-------------|
| **01_Fase3Completo.sql** | Script principal que crea la base de datos, esquemas, tablas, restricciones, claves primarias, claves foráneas e índices. |
| **02_ObjetosProgramables.sql** | Contiene los procedimientos almacenados (Stored Procedures) utilizados por la aplicación. |
| **03_CambiosBD.sql** *(opcional)* | Modificaciones realizadas posteriormente sobre la estructura de la base de datos. |

---

# 🚀 Instalación

Para reconstruir completamente la base de datos, ejecutar los archivos en el siguiente orden.

## Paso 1

Ejecutar:

```text
01_Fase3Completo.sql
```

Este script realiza las siguientes tareas:

- Crea la base de datos.
- Crea los esquemas necesarios.
- Crea todos los tipos de datos definidos.
- Crea las tablas.
- Define las relaciones entre tablas.
- Agrega claves primarias y foráneas.
- Crea restricciones (CHECK, UNIQUE, DEFAULT).
- Crea índices para optimizar consultas.

---

## Paso 2

Ejecutar:

```text
02_ObjetosProgramables.sql
```

Este archivo crea los objetos programables utilizados por el sistema, tales como:

- Stored Procedures
- Procedimientos para consultas
- Procedimientos para inserciones
- Procedimientos para actualizaciones
- Procedimientos para reportes

---

## Paso 3 *(si aplica)*

Ejecutar:

```text
03_CambiosBD.sql
```

Este script contiene modificaciones adicionales realizadas después de la creación inicial de la base de datos.

---

# 💾 Motor de Base de Datos

El proyecto fue desarrollado utilizando:

- Microsoft SQL Server

---

# 📊 Modelo de Datos

La base de datos está organizada en diferentes esquemas para separar la información según su responsabilidad.

## Catalogo

Contiene la información maestra del sistema.

Ejemplos:

- Artistas
- Álbumes
- Canciones
- Géneros

---

## Operacion

Contiene la información generada por los usuarios.

Ejemplos:

- Usuarios
- Suscripciones
- Reproducciones
- Playlists
- Pagos

---

## Reportes

Incluye consultas y estructuras destinadas a la generación de reportes.

---

# 📌 Recomendaciones

Antes de ejecutar los scripts:

- Utilizar Microsoft SQL Server 2019 o superior.
- Ejecutar los scripts con permisos de administrador.
- Ejecutar los archivos respetando el orden indicado.

---

# 👨‍💻 Proyecto

**SoundStream**

Aplicación web desarrollada como proyecto académico para la asignatura **Bases de Datos II**, implementando una plataforma similar a Spotify mediante Django y Microsoft SQL Server.

---

Autor

**Abel Ramos**

GitHub:
https://github.com/AbelRamos16