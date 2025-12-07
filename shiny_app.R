# install.packages(c("shiny", "ggplot2", "dplyr", "arrow"))
library(shiny)
library(ggplot2)
library(dplyr)
library(arrow)

# Cargar el dataset Feather una vez al iniciar la app
data <- arrow::read_feather("auto_mpg.feather")

ui <- fluidPage(
  titlePanel("🚗 Auto MPG Explorer - Análisis de Eficiencia"),
  
  sidebarLayout(
    sidebarPanel(
      sliderInput("year_filter", 
                  "Filtrar por Año del Modelo:",
                  min = min(data$model_year), 
                  max = max(data$model_year), 
                  value = c(min(data$model_year), max(data$model_year)),
                  sep = ""),
      
      selectInput("cyl_filter", 
                  "Filtrar por Cilindros:", 
                  choices = sort(unique(data$cylinders)), 
                  multiple = TRUE, 
                  selected = sort(unique(data$cylinders))),
      
      selectInput("xaxis", 
                  "Seleccionar Eje X (Predictor):", 
                  choices = c("weight", "horsepower", "displacement", "acceleration"))
    ),
    
    mainPanel(
      plotOutput("mainPlot"),
      h3("Estadísticas de MPG Filtrado"),
      verbatimTextOutput("statsOutput")
    )
  )
)

server <- function(input, output) {
  
  # Reactivo para filtrar los datos
  filtered_data <- reactive({
    data %>%
      filter(model_year >= input$year_filter[1] & model_year <= input$year_filter[2]) %>%
      filter(cylinders %in% input$cyl_filter)
  })
  
  # Renderizar el gráfico
  output$mainPlot <- renderPlot({
    ggplot(filtered_data(), aes_string(x=input$xaxis, y="mpg", color="origin")) +
      geom_point(size=3, alpha=0.6) +
      geom_smooth(method = "lm", se = FALSE, color="black", linetype="dashed") +
      labs(title = paste("MPG vs.", tools::toTitleCase(input$xaxis)), 
           y = "MPG (Millas por Galón)",
           color = "Origen") +
      theme_minimal()
  })
  
  # Renderizar estadísticas
  output$statsOutput <- renderPrint({
    data_to_summarize <- filtered_data()$mpg
    if (length(data_to_summarize) > 0) {
      summary(data_to_summarize)
    } else {
      "No hay datos para los filtros seleccionados."
    }
  })
}

shinyApp(ui, server)