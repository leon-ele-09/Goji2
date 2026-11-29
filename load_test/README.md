# Prueba de carga con Locust

`locustfile.py` ejecuta un flujo end-to-end contra la API de Goji:

1. Crea un usuario unico con `uuid`.
2. Crea un proyecto cuyo owner es ese usuario.
3. Crea otro usuario y lo agrega al proyecto con `POST /projects/{id}/users`.
4. Crea una tarea asignada al usuario owner dentro del proyecto.
5. Crea dos alarmas futuras para la tarea y el usuario.
6. Consulta usuario, proyecto, tarea, tareas por proyecto, alarma y alarmas por tarea.
7. Cancela las alarmas. El segundo cancel de una alarma ya cancelada acepta `409` como resultado esperado.
8. Consulta `GET /health`.

Cada iteracion genera usuarios, proyectos, tareas y alarmas nuevas con nombres y emails unicos.

## Instalacion

Desde la raiz del repositorio:

```bash
cd load_test
python3 -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
pip install locust
```

En Windows, activa el entorno con:

```powershell
.venv\Scripts\activate
```

## Ejecucion

La API debe estar disponible en `http://localhost:8080`.

### Modo web

```bash
locust -f load_test/locustfile.py --host http://localhost:8080
```

Abre `http://localhost:8089` y configura el numero de usuarios y la tasa de aparicion desde la interfaz.

### Modo headless

```bash
locust -f load_test/locustfile.py --host http://localhost:8080 --headless -u 50 -r 5 -t 2m
```

- `-u 50`: 50 usuarios virtuales.
- `-r 5`: 5 usuarios nuevos por segundo.
- `-t 2m`: duracion total de 2 minutos.

Para ver solo el resumen final:

```bash
locust -f load_test/locustfile.py --host http://localhost:8080 --headless -u 50 -r 5 -t 2m --only-summary
```

Tambien puedes cambiar la URL con la variable de entorno `GOJI_BASE_URL`; `--host` tiene prioridad cuando se especifica:

```bash
GOJI_BASE_URL=http://localhost:5077 locust -f load_test/locustfile.py
```

Las rutas con identificadores usan nombres agrupados en Locust, por ejemplo `GET /users/{id}`, para que las estadisticas no generen una fila por cada id.
