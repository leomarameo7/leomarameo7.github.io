library(shiny)
library(leaflet)

effects <- read.csv("effects.csv")

ui <- fluidPage(
  titlePanel("Beavers in Swiss streams: a demonstration app"),
  div(class = "alert alert-warning",
      strong("Demonstration only. "),
      "Dissolved organic carbon uses real, public field data. Species richness and nitrogen ",
      "are invented (simulated) numbers and say nothing about real beaver effects."),
  sidebarLayout(
    sidebarPanel(
      width = 3,
      selectInput("variable", "What changes with beavers?", choices = c(
        "Dissolved organic carbon (real data)" = "Dissolved organic carbon",
        "Arthropod species (SIMULATED)" = "Arthropod species",
        "Fish species (SIMULATED)" = "Fish species",
        "Plant species (SIMULATED)" = "Plant species",
        "Nitrate nitrogen (SIMULATED)" = "Nitrogen (nitrate)")),
      uiOutput("summary"),
      helpText("Each dot is a beaver site. Colour shows the estimated change from a Bayesian",
               "spatial model (Gaussian process over the coordinates). Click a dot for details."),
      helpText("DOC is downstream minus upstream of the beaver ponds, averaged over seasons.",
               "Simulated layers mimic beaver reach minus control."),
      helpText("This is a simplified demonstration model, not the analysis of the research manuscript."),
      tags$a(href = "https://github.com/leomarameo7/beavers_DOC", target = "_blank",
             "DOC data and research code")
    ),
    mainPanel(width = 9, uiOutput("flag"), leafletOutput("map", height = 520))
  )
)

server <- function(input, output, session) {
  current <- reactive(effects[effects$variable == input$variable, ])

  output$flag <- renderUI({
    real <- current()$data_type[1] == "real"
    h4(if (real) "Real field data" else "SIMULATED DATA: invented for this demonstration",
       style = if (real) "color:#2c6e63" else "color:#b00020; font-weight:bold")
  })

  output$summary <- renderUI({
    x <- current()
    tags$p(strong(sprintf("%+.2f %s", mean(x$effect), x$unit[1])), br(),
           sprintf("average estimated change across %d sites", nrow(x)), br(),
           sprintf("%d sites with at least 95%% probability of an increase",
                   sum(x$p_increase >= 0.95)))
  })

  output$map <- renderLeaflet({
    leaflet() |> addTiles() |> fitBounds(5.9, 45.8, 10.5, 47.85)
  })

  observe({
    x <- current()
    # cap the colour scale so a few extreme sites do not flatten the rest
    limit <- unname(quantile(abs(x$effect), 0.95))
    shade <- pmax(pmin(x$effect, limit), -limit)
    pal <- colorNumeric("RdBu", c(-limit, limit), reverse = TRUE)
    leafletProxy("map") |> clearMarkers() |> clearControls() |>
      addCircleMarkers(
        data = x, lng = ~lon, lat = ~lat, radius = 7, weight = 1, color = "#333333",
        fillColor = pal(shade), fillOpacity = 0.9,
        popup = sprintf(
          "<b>%s</b><br>%s%s<br>Change: %+.2f %s<br>95%% interval: %+.2f to %+.2f<br>Probability of an increase: %.0f%%",
          x$id, x$variable, ifelse(x$data_type == "real", "", " (SIMULATED)"),
          x$effect, x$unit, x$lower, x$upper, 100 * x$p_increase)) |>
      addLegend("bottomright", pal = pal, values = c(-limit, limit), title = x$unit[1])
  })
}

shinyApp(ui, server)
