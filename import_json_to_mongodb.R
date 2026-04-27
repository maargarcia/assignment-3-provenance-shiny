

# MongoDB connection
mongo_url <- "mongodb://localhost:27017"

# Database and collection
db_name <- "assignment3_provenance"
collection_name <- "provenance_logs"

mongo_collection <- mongo(
  collection = collection_name,
  db = db_name,
  url = mongo_url
)

json_files <- list.files(
  path = "data/json_logs",
  pattern = "\\.json$",
  full.names = TRUE
)

if (length(json_files) != 100) {
  warning(paste("Expected 100 JSON files, but found", length(json_files)))
}

for (file in json_files) {
  
  json_text <- readLines(file, warn = FALSE)
  json_text <- paste(json_text, collapse = "\n")
  
  mongo_collection$insert(json_text)
}

total_records <- mongo_collection$count()

print(paste("Total records imported:", total_records))