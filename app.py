import pandas as pd
import joblib
import os
import mysql.connector # Asegúrate de tener pip install mysql-connector-python
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
from typing import Dict, Any

# --- Carga de Activos (Al inicio para rendimiento) ---
try:
    model = joblib.load("model_mpg.pkl")
    model_cols = joblib.load("model_columns.pkl")
    print("Modelo y columnas cargados exitosamente.")
except FileNotFoundError as e:
    print(f"Error al cargar archivos .pkl: {e}. Asegúrate de ejecutar model_train.py.")
    model = None
    model_cols = None

app = FastAPI(title="Auto MPG Prediction API")

# --- Configuración de Base de Datos (usando variables de entorno) ---
def get_db_connection():
    try:
        conn = mysql.connector.connect(
            host=os.environ.get("DB_HOST", "auto-mpg-commu.xxxxxx.us-east-2.rds.amazonaws.com"),
            user=os.environ.get("DB_USER", "admin"),
            password=os.environ.get("DB_PASS", "ITAM99qs_"),
            database=os.environ.get("DB_NAME", "auto-mpg")
        )
        return conn
    except mysql.connector.Error as err:
        print(f"Error de conexión a MySQL: {err}")
        return None

# --- Modelo de Pydantic para la Entrada ---
class CarFeatures(BaseModel):
    cylinders: int
    displacement: float
    horsepower: float
    weight: float
    acceleration: float
    model_year: int
    origin: str # Debe ser "USA", "Europe", o "Japan"

# --- Lógica de Inserción en DB ---
def log_prediction(data: CarFeatures, prediction: float):
    conn = get_db_connection()
    if conn is None:
        return False
        
    cursor = conn.cursor()
    # Asegúrate que las columnas coincidan con tu CREATE TABLE
    sql = """
    INSERT INTO predictions (cylinders, horsepower, weight, origin, prediction)
    VALUES (%s, %s, %s, %s, %s)
    """
    try:
        cursor.execute(sql, (
            data.cylinders,
            data.horsepower,
            data.weight,
            data.origin,
            prediction
        ))
        conn.commit()
        return True
    except mysql.connector.Error as err:
        print(f"Error al insertar en DB: {err}")
        return False
    finally:
        cursor.close()
        conn.close()

# --- Endpoint de Predicción ---
@app.post("/predict")
def predict(car: CarFeatures) -> Dict[str, Any]:
    if model is None:
        raise HTTPException(status_code=500, detail="El modelo no está cargado.")

    # 1. Crear DataFrame a partir del input
    df = pd.DataFrame([car.model_dump()])
    
    # 2. One-Hot Encoding de 'origin'
    # Utilizar las mismas columnas que se usaron en el entrenamiento (drop_first=True)
    df_encoded = pd.get_dummies(df, columns=['origin'], drop_first=True)
    
    # 3. Alineación de Columnas (CRÍTICO)
    # Reindexar para asegurar que el orden y existencia de las columnas sea idéntica a model_cols
    df_final = df_encoded.reindex(columns=model_cols, fill_value=0)
    
    # 4. Predicción
    prediction = model.predict(df_final)[0]
    
    # 5. Logging a la DB
    log_prediction(car, prediction)
    
    return {"mpg_prediction": round(prediction, 2)}

# --- Endpoint de Estadísticas ---
@app.get("/stats")
def get_stats() -> Dict[str, Any]:
    conn = get_db_connection()
    if conn is None:
        raise HTTPException(status_code=503, detail="No se pudo conectar a la base de datos.")
    
    cursor = conn.cursor(dictionary=True)
    
    # Consulta para obtener conteo, promedio, min y max de predicciones
    sql = """
    SELECT 
        COUNT(*) AS count, 
        AVG(prediction) AS average, 
        MAX(prediction) AS max, 
        MIN(prediction) AS min
    FROM predictions
    """
    
    try:
        cursor.execute(sql)
        stats = cursor.fetchone()
        
        # Formatear los resultados
        if stats and stats['count'] > 0:
            result = {
                "total_requests": stats['count'],
                "average_mpg_prediction": round(stats['average'], 2),
                "maximum_mpg_prediction": round(stats['max'], 2),
                "minimum_mpg_prediction": round(stats['min'], 2),
            }
        else:
            result = {"message": "No hay predicciones registradas aún.", "total_requests": 0}
            
        return result
        
    except mysql.connector.Error as err:
        print(f"Error al consultar DB para stats: {err}")
        raise HTTPException(status_code=500, detail="Error interno al consultar estadísticas.")
    finally:
        cursor.close()
        conn.close()
