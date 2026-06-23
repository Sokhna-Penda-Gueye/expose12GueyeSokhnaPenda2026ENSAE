# 03_download_viirs.R
# Téléchargement des fichiers VIIRS .h5 (uniquement si absents ou corrompus)

# Lecture du fichier d'URLs
urls_df <- read.csv("Data/LAADS_query.2026-06-06T09_24.csv", stringsAsFactors = FALSE)
colnames(urls_df) <- c("fileId", "url", "taille_octets")

urls_df$tuile <- regmatches(urls_df$url, regexpr("h\\d{2}v\\d{2}", urls_df$url))
urls_df$annee <- as.integer(regmatches(urls_df$url,
                                       regexpr("(?<=A)\\d{4}", urls_df$url, perl = TRUE)))

tuiles_uemoa <- c("h16v07", "h17v07", "h18v07", "h19v07",
                  "h16v08", "h17v08", "h18v08", "h19v08")
urls_df <- urls_df[urls_df$tuile %in% tuiles_uemoa, ]

# Dossier de destination
dossier_h5 <- "Data/VIIRS_h5"
dir.create(dossier_h5, showWarnings = FALSE, recursive = TRUE)

# Token NASA (remplacez par le vôtre)
nasa_token <- "VOTRE_TOKEN_ICI"

for (i in 1:nrow(urls_df)) {
  url_i <- urls_df$url[i]
  nom_fichier <- basename(url_i)
  chemin_local <- file.path(dossier_h5, nom_fichier)
  
  # Si le fichier existe déjà ET fait plus de 10 Mo → on saute
  if (file.exists(chemin_local) && file.size(chemin_local) > 10e6) {
    cat(sprintf("[%d/%d] Déjà OK : %s\n", i, nrow(urls_df), nom_fichier))
    next
  }
  
  cat(sprintf("[%d/%d] Téléchargement : %s ...\n", i, nrow(urls_df), nom_fichier))
  
  reponse <- httr::GET(
    url = url_i,
    config = httr::add_headers(Authorization = paste("Bearer", nasa_token)),
    httr::write_disk(chemin_local, overwrite = TRUE),
    httr::progress()
  )
  
  taille_mb <- file.size(chemin_local) / 1e6
  if (httr::status_code(reponse) == 200 && taille_mb > 10) {
    cat(sprintf("   OK — %.1f MB\n", taille_mb))
  } else {
    cat(sprintf("   Fichier invalide (code %d, taille %.2f Mo). Vérifiez votre token.\n",
                httr::status_code(reponse), taille_mb))
  }
  
  Sys.sleep(1)
}

cat("Téléchargement terminé.\n")