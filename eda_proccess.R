# install.packages(c("readr", "dplyr", "ggplot2", "arrow"))
library(readr)
library(dplyr)
library(ggplot2)
library(arrow)

# --- 1. Carga y Preparación de Datos ---
data <- read_csv("auto_mpg_clean.csv")

# Eliminar car_name para el modelado, pero mantenerlo para referencia si es necesario
data_clean <- data %>%
  select(-car_name)

# Convertir 'horsepower' a numérica (puede ser character por el '?' que Bash debe haber quitado, 
# pero lo aseguramos para evitar errores)
data_clean$horsepower <- as.numeric(data_clean$horsepower)

# Convertir 'origin' (1, 2, 3) a Factor con etiquetas
data_clean$origin <- factor(data_clean$origin, 
                            levels = c(1, 2, 3), 
                            labels = c("USA", "Europe", "Japan"))

message("Tipos de datos después de la conversión:")
print(glimpse(data_clean))

# --- 2. Análisis Univariado y Bivariado ---
message("\n--- Análisis Univariado (Resumen) ---")
print(summary(data_clean))

message("\n--- Análisis Bivariado (Correlaciones Numéricas) ---")
# Seleccionar solo columnas numéricas para correlación
numeric_data <- data_clean %>% 
  select_if(is.numeric)
print(cor(numeric_data))

message("\n--- MPG promedio por Origen ---")
avg_mpg_by_origin <- data_clean %>%
  group_by(origin) %>%
  summarise(avg_mpg = mean(mpg, na.rm = TRUE))
print(avg_mpg_by_origin)

# --- 3. Visualizaciones (Guardar en archivos) ---

# Boxplot de Eficiencia por Origen
p1 <- ggplot(data_clean, aes(x = origin, y = mpg, fill = origin)) +
  geom_boxplot() +
  labs(title = "Eficiencia de Combustible (MPG) por Origen", x = "Origen", y = "MPG") +
  theme_minimal()

ggsave("boxplot_mpg_by_origin.png", plot = p1, width = 6, height = 4)
# 

# Scatterplot de Peso vs Eficiencia
p2 <- ggplot(data_clean, aes(x = weight, y = mpg, color = origin)) +
  geom_point(alpha = 0.7) +
  geom_smooth(method = "lm", se = FALSE) + # Línea de tendencia lineal
  labs(title = "Relación entre Peso y MPG", x = "Peso (lbs)", y = "MPG") +
  theme_minimal()

ggsave("scatterplot_weight_vs_mpg.png", plot = p2, width = 7, height = 5)
# 

message("Gráficos guardados: boxplot_mpg_by_origin.png y scatterplot_weight_vs_mpg.png")

# --- 4. Guardar en Formato Feather ---
write_feather(data_clean, "auto_mpg.feather")
message("\nDataset procesado guardado en auto_mpg.feather")