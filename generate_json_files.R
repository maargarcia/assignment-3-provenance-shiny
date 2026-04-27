library(jsonlite)
library(lubridate)

# Create folder if it does not exist
dir.create("data/json_logs", recursive = TRUE, showWarnings = FALSE)

set.seed(123)

execution_nodes <- c("cresselia", "darkrai", "lucario", "mewtwo", "gengar")
users <- c("salle_alumni", "bio_user_01", "lab_technician", "genomics_admin")
categories <- c("Genet", "RNA-seq", "WGS", "Exome")

for (i in 1:100) {
  
  sample_id <- sprintf("3D_%03d_S%d", i, sample(1:9, 1))
  
  start_time <- as.POSIXct("2026-03-31 08:00:00", tz = "UTC") + sample(1:50000, 1)
  duration_seconds <- sample(120:1200, 1)
  end_time <- start_time + duration_seconds
  
  sha_status <- sample(
    c("La suma coincide", "ERROR checksum mismatch"),
    size = 1,
    prob = c(0.9, 0.1)
  )
  
  seqfu_status <- sample(
    c("OK PE", "ERROR FASTQ format"),
    size = 1,
    prob = c(0.92, 0.08)
  )
  
  total_size <- sample(1000000000:8000000000, 1)
  file_count <- sample(2:6, 1)
  node <- sample(execution_nodes, 1)
  user <- sample(users, 1)
  category <- sample(categories, 1)
  
  record <- list(
    "@context" = "http://www.w3.org/ns/prov#",
    "@id" = paste0("urn:uuid:", paste(sample(c(0:9, letters[1:6]), 32, replace = TRUE), collapse = "")),
    "@type" = "Activity",
    label = paste("Processament complet de", sample_id),
    startTime = format(start_time, "%Y-%m-%dT%H:%M:%SZ"),
    endTime = format(end_time, "%Y-%m-%dT%H:%M:%SZ"),
    executionNode = node,
    sourceDirectory = "/data/input/",
    destinationDirectory = paste0("/data/output/", sample_id),
    
    wasAssociatedWith = list(
      list(
        "@type" = "SoftwareAgent",
        label = "seqfu",
        version = "1.22.3"
      ),
      list(
        "@type" = "SoftwareAgent",
        label = "sha256sum",
        version = "sha256sum (GNU coreutils) 8.32"
      ),
      list(
        "@type" = "SoftwareAgent",
        label = "Pipeline Nextflow fastq_prov",
        repository = "local",
        commitId = "N/A",
        revision = "N/A"
      ),
      list(
        "@id" = paste0("urn:person:", user),
        "@type" = "Person",
        label = paste("Usuari executor:", user),
        actedOnBehalfOf = list(
          "@id" = "https://ror.org/01y990p52",
          "@type" = "Organization",
          label = "La Salle"
        )
      )
    ),
    
    generated = list(
      list(
        "@type" = "Entity",
        label = "Verificació SHA256",
        description = "Resultat de la comprovació de checksum a destí",
        value = paste(sample_id, "_R1_001.fastq.gz:", sha_status,
                      sample_id, "_R2_001.fastq.gz:", sha_status)
      ),
      list(
        "@type" = "Entity",
        label = "Verificació Seqfu",
        description = "Resultat de la comprovació d'integritat del format FASTQ",
        value = paste(seqfu_status, sample_id, "_R1_001.fastq.gz 0 0 0")
      ),
      list(
        "@type" = "Entity",
        label = "FASTQ Files",
        totalSizeBytes = as.character(total_size),
        category = category,
        fileCount = as.character(file_count)
      )
    )
  )
  
  file_name <- sprintf("data/json_logs/provenance_%03d.json", i)
  
  write_json(
    record,
    path = file_name,
    pretty = TRUE,
    auto_unbox = TRUE
  )
}