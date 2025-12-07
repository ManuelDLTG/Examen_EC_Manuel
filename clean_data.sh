#!/bin/bash

# --- Variables ---
DATA_URL="https://archive.ics.uci.edu/ml/machine-learning-databases/auto-mpg/auto-mpg.data"
RAW_FILE="auto-mpg.data"
CLEAN_FILE="auto_mpg_clean.csv"

# Encabezado (Crucial para R/Python)
HEADER="mpg,cylinders,displacement,horsepower,weight,acceleration,model_year,origin,car_name"

echo "Descargando dataset..."
# Descargar el archivo
wget -O "$RAW_FILE" "$DATA_URL"

echo "Limpiando y creando $CLEAN_FILE..."
# 1. Eliminar espacios iniciales, comprimir múltiples espacios a uno solo (tr -s ' ')
# 2. Reemplazar el espacio restante por coma (sed 's/ /,/g')
# 3. Eliminar líneas con valores faltantes '?' (grep -v "?")
# 4. Agregar el encabezado al inicio (printf)

# Nota: El archivo original tiene una mezcla de espacios/tabs, tr -s ' ' es la forma más robusta.
# A veces, después de la compresión de espacios, queda un espacio antes de la primera columna, lo manejamos con el segundo sed.

(
    printf "%s\n" "$HEADER"
    cat "$RAW_FILE" |
    tr -s ' ' |
    sed 's/ /,/g' |
    grep -v "?" |
    # Remover coma inicial si existiera, aunque el tr/sed anterior lo maneja bien
    sed 's/^,//g'
) > "$CLEAN_FILE"

echo "Limpieza completada. Archivo generado: $CLEAN_FILE"

# Opcional: Mostrar las primeras líneas
head "$CLEAN_FILE"