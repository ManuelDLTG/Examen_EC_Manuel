# Usa una imagen base de Python ligera
FROM python:3.11-slim

# Establecer el directorio de trabajo dentro del contenedor
WORKDIR /app

# Copiar el archivo de requisitos e instalar dependencias
# Esto ayuda a aprovechar el cache de Docker si los requisitos no cambian
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copiar el resto de los archivos necesarios
# app.py, model_mpg.pkl, model_columns.pkl
COPY . .

# Puerto que la aplicación FastAPI escuchará (interno del contenedor)
EXPOSE 8000

# Comando para ejecutar la aplicación usando Uvicorn (servidor ASGI)
CMD ["uvicorn", "app:app", "--host", "0.0.0.0", "--port", "8000"]