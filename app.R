library(shiny)
library(shinydashboard)
library(mongolite)
library(jsonlite)
library(DT)
library(dplyr)
library(lubridate)
library(ggplot2)

ui <- dashboardPage(
  
  dashboardHeader(title = "Genomic Provenance Monitor"),
  
  dashboardSidebar(
    sidebarMenu(
      menuItem("Dashboard", tabName = "dashboard", icon = icon("chart-line")),
      menuItem("Provenance Schema", tabName = "schema", icon = icon("file-code"))
    ),
    
    hr(),
    
    selectInput(
      inputId = "node_filter",
      label = "Filter by execution node:",
      choices = c("All"),
      selected = "All"
    ),
    
    sliderInput(
      inputId = "duration_filter",
      label = "Maximum duration in minutes:",
      min = 0,
      max = 30,
      value = 30
    )
  ),
  
  dashboardBody(
    tabItems(
      
      tabItem(
        tabName = "dashboard",
        
        fluidRow(
          valueBoxOutput("total_records"),
          valueBoxOutput("avg_duration"),
          valueBoxOutput("total_nodes")
        ),
        
        fluidRow(
          box(
            title = "Provenance Records",
            width = 12,
            DTOutput("provenance_table")
          )
        ),
        
        fluidRow(
          box(
            title = "Average Duration by Execution Node",
            width = 6,
            plotOutput("duration_plot")
          ),
          box(
            title = "Number of Records by Execution Node",
            width = 6,
            plotOutput("node_plot")
          )
        )
      ),
      
      tabItem(
        tabName = "schema",
        
        box(
          title = "Selected Full Provenance Schema",
          width = 12,
          verbatimTextOutput("full_schema")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  # Connect to local MongoDB database
  mongo_collection <- mongo(
    collection = "provenance_logs",
    db = "assignment3_provenance",
    url = "mongodb://localhost:27017"
  )
  
  # Read all provenance records from MongoDB
  provenance_data <- reactive({
    mongo_collection$find('{}')
  })
  
  # Create a clean summary table for the dashboard
  summary_data <- reactive({
    
    data <- provenance_data()
    
    data %>%
      mutate(
        startTime = ymd_hms(startTime),
        endTime = ymd_hms(endTime),
        duration_seconds = as.numeric(difftime(endTime, startTime, units = "secs")),
        duration_minutes = round(duration_seconds / 60, 2),
        activity_id = `@id`
      ) %>%
      select(
        activity_id,
        label,
        executionNode,
        startTime,
        endTime,
        duration_minutes
      )
  })
  
  # Update execution node filter dynamically
  observe({
    
    data <- summary_data()
    
    nodes <- unique(data$executionNode)
    nodes <- sort(nodes)
    
    updateSelectInput(
      session,
      "node_filter",
      choices = c("All", nodes),
      selected = "All"
    )
  })
  
  # Apply sidebar filters
  filtered_data <- reactive({
    
    data <- summary_data()
    
    if (input$node_filter != "All") {
      data <- data %>%
        filter(executionNode == input$node_filter)
    }
    
    data <- data %>%
      filter(duration_minutes <= input$duration_filter)
    
    data
  })
  
  # Total records value box
  output$total_records <- renderValueBox({
    valueBox(
      value = nrow(filtered_data()),
      subtitle = "Total provenance records",
      icon = icon("database"),
      color = "blue"
    )
  })
  
  # Average duration value box
  output$avg_duration <- renderValueBox({
    
    avg_value <- mean(filtered_data()$duration_minutes, na.rm = TRUE)
    
    valueBox(
      value = round(avg_value, 2),
      subtitle = "Average duration in minutes",
      icon = icon("clock"),
      color = "green"
    )
  })
  
  # Number of execution nodes value box
  output$total_nodes <- renderValueBox({
    valueBox(
      value = length(unique(filtered_data()$executionNode)),
      subtitle = "Execution nodes",
      icon = icon("server"),
      color = "purple"
    )
  })
  
  # Interactive provenance table
  output$provenance_table <- renderDT({
    
    datatable(
      filtered_data(),
      selection = "single",
      options = list(
        pageLength = 10,
        scrollX = TRUE
      )
    )
  })
  
  # Plot: average duration by execution node
  output$duration_plot <- renderPlot({
    
    filtered_data() %>%
      group_by(executionNode) %>%
      summarise(
        avg_duration = mean(duration_minutes, na.rm = TRUE),
        .groups = "drop"
      ) %>%
      ggplot(aes(x = executionNode, y = avg_duration)) +
      geom_col() +
      labs(
        x = "Execution Node",
        y = "Average Duration (minutes)"
      ) +
      theme_minimal()
  })
  
  # Plot: number of records by execution node
  output$node_plot <- renderPlot({
    
    filtered_data() %>%
      count(executionNode) %>%
      ggplot(aes(x = executionNode, y = n)) +
      geom_col() +
      labs(
        x = "Execution Node",
        y = "Number of Records"
      ) +
      theme_minimal()
  })
  
  # Get the full provenance record selected in the table
  selected_record <- reactive({
    
    selected_row <- input$provenance_table_rows_selected
    
    if (length(selected_row) == 0) {
      return(NULL)
    }
    
    selected_activity_id <- filtered_data()[selected_row, "activity_id", drop = TRUE]
    
    full_data <- provenance_data()
    
    full_record <- full_data %>%
      filter(`@id` == selected_activity_id)
    
    full_record
  })
  
  # Display the full Provenance schema as JSON
  output$full_schema <- renderPrint({
    
    record <- selected_record()
    
    if (is.null(record)) {
      cat("Click one row in the table to display the full Provenance schema.")
    } else {
      cat(jsonlite::toJSON(record, pretty = TRUE, auto_unbox = TRUE))
    }
  })
}

shinyApp(ui, server)