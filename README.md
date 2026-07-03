# 🎵 SoundStream

> Plataforma web de streaming de música inspirada en Spotify, desarrollada como proyecto académico para la asignatura **Bases de Datos II**.

![Python](https://img.shields.io/badge/Python-3.x-blue?logo=python)
![Django](https://img.shields.io/badge/Django-Framework-092E20?logo=django)
![SQL%20Server](https://img.shields.io/badge/SQL%20Server-Database-CC2927?logo=microsoftsqlserver)
![HTML5](https://img.shields.io/badge/HTML5-E34F26?logo=html5&logoColor=white)
![CSS3](https://img.shields.io/badge/CSS3-1572B6?logo=css3&logoColor=white)
![JavaScript](https://img.shields.io/badge/JavaScript-F7DF1E?logo=javascript&logoColor=black)

---

## 📖 Descripción

**SoundStream** es una plataforma web de música que simula el funcionamiento de servicios como Spotify.

El sistema permite gestionar usuarios, artistas, álbumes, canciones, listas de reproducción, suscripciones y reproducciones mediante una base de datos relacional implementada en **Microsoft SQL Server** y una aplicación desarrollada con **Django**.

---

## ✨ Funcionalidades

- 👤 Gestión de usuarios
- 🎤 Administración de artistas
- 💿 Gestión de álbumes
- 🎵 Catálogo de canciones
- ❤️ Canciones favoritas
- 📂 Listas de reproducción
- 💳 Gestión de suscripciones
- ▶️ Registro de reproducciones
- 📊 Consultas y reportes SQL
- ⚙️ Procedimientos almacenados (Stored Procedures)

---

## 🛠️ Tecnologías utilizadas

- Python
- Django
- Microsoft SQL Server
- HTML5
- CSS3
- JavaScript
- Bootstrap

---

## 📂 Estructura del proyecto

```text
soundstream-fase4/

├── assets/                # Recursos gráficos
├── soundstream/           # Proyecto Django
├── sql/                   # Scripts de la base de datos
│   ├── 01_Fase3Completo.sql
│   ├── 02_ObjetosProgramables.sql
│   └── 03_CambiosBD.sql
│
├── requirements.txt
├── README.md
└── .gitignore
```

---

## 🚀 Instalación

### 1. Clonar el repositorio

```bash
git clone https://github.com/AbelRamos16/soundstream-fase4.git
```

### 2. Entrar al proyecto

```bash
cd soundstream-fase4
```

### 3. Crear entorno virtual

```bash
python -m venv venv
```

### 4. Activar el entorno virtual

Windows

```bash
venv\Scripts\activate
```

Linux / macOS

```bash
source venv/bin/activate
```

### 5. Instalar dependencias

```bash
pip install -r requirements.txt
```

### 6. Ejecutar el servidor

```bash
python manage.py runserver
```

---

## 🗄️ Base de datos

Los scripts SQL se encuentran en la carpeta:

```text
/sql
```

Orden recomendado:

1. `01_Fase3Completo.sql`
2. `02_ObjetosProgramables.sql`
3. `03_CambiosBD.sql` *(si aplica)*

---

## 📸 Capturas

Puedes colocar aquí capturas de la aplicación.

```text
assets/screenshots/login.png
assets/screenshots/home.png
assets/screenshots/profile.png
```

---

## 👨‍💻 Autor

**Abel Ramos**

GitHub:
https://github.com/AbelRamos16

---

## 📄 Licencia

Proyecto desarrollado con fines académicos para la asignatura **Bases de Datos II**.