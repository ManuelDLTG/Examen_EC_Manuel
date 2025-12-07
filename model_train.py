import pandas as pd
import pyarrow.feather as feather
import joblib
from sklearn.model_selection import train_test_split
from sklearn.ensemble import RandomForestRegressor
from sklearn.metrics import mean_squared_error, r2_score

# --- 1. Cargar Datos y One-Hot Encoding ---
print("Cargando y codificando datos...")
data = feather.read_feather("auto_mpg.feather")

# One-Hot Encoding para la variable categórica 'origin'
# drop_first=True elimina una columna para evitar colinealidad (dummy variable trap)
data_encoded = pd.get_dummies(data, columns=['origin'], drop_first=True)

# Definir X (features) y y (target)
X = data_encoded.drop("mpg", axis=1)
y = data_encoded["mpg"]

# Guardar la lista de columnas (CRUCIAL para la API)
model_cols = X.columns.tolist()
joblib.dump(model_cols, "model_columns.pkl")
print(f"Columnas del modelo guardadas en model_columns.pkl: {model_cols}")

# --- 2. Entrenamiento y Evaluación ---
X_train, X_test, y_train, y_test = train_test_split(X, y, test_size=0.2, random_state=42)

print("Entrenando RandomForestRegressor...")
model = RandomForestRegressor(n_estimators=100, random_state=42)
model.fit(X_train, y_train)

# Predicción y Evaluación
y_pred = model.predict(X_test)
mse = mean_squared_error(y_test, y_pred)
r2 = r2_score(y_test, y_pred)

print("\n--- Evaluación del Modelo ---")
print(f"Error Cuadrático Medio (MSE): {mse:.4f}")
print(f"Coeficiente de Determinación (R²): {r2:.4f}")

# --- 3. Guardar Modelo ---
joblib.dump(model, "model_mpg.pkl")
print("Modelo guardado en model_mpg.pkl")
