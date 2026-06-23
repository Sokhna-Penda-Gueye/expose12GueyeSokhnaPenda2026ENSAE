# 04_extract_viirs.R
# Extraction zonale VIIRS par année → output/data/viirs_uemoa_2012_2025.csv
# (Ne télécharge rien – suppose que les .h5 sont déjà dans Data/VIIRS_h5)

library(terra)
library(exactextractr)
library(sf)
library(dplyr)

dossier_h5 <- "Data/VIIRS_h5"
fichiers_h5 <- list.files(dossier_h5, pattern = "\\.h5$", full.names = TRUE)

if (length(fichiers_h5) == 0) {
  stop("Aucun fichier .h5 trouvé dans Data/VIIRS_h5. Exécutez d'abord 03_download_viirs.R.")
}

fichiers_df <- data.frame(
  chemin = fichiers_h5,
  annee  = as.integer(regmatches(basename(fichiers_h5),
                                 regexpr("(?<=A)\\d{4}", basename(fichiers_h5), perl = TRUE))),
  stringsAsFactors = FALSE
)

# Shapefile UEMOA corrigé
uemoa <- st_read("output/data/Limites_UEMOA/uemoa_corrige.shp")

# --- Initialisation robuste du data.frame ---
resultats_final <- data.frame(
  annee     = integer(),
  GID_0     = character(),
  COUNTRY   = character(),
  viirs_sum = numeric(),
  stringsAsFactors = FALSE
)

# --- Boucle sur les années ---
for (an in sort(unique(fichiers_df$annee))) {
  cat(sprintf("Année %d ...\n", an))
  
  # Lecture des rasters (méthode originale éprouvée : subds = 5)
  rasters <- lapply(fichiers_df$chemin[fichiers_df$annee == an], function(f) {
    r <- tryCatch(
      rast(f, subds = 5),
      error = function(e) NULL
    )
    if (!is.null(r)) {
      r[r == -999.9] <- NA
    }
    r
  })
  
  # Supprimer les éventuels NULL
  rasters <- rasters[!sapply(rasters, is.null)]
  
  if (length(rasters) == 0) {
    cat("  Aucun raster valide pour cette année.\n")
    next
  }
  
  # Mosaïque des tuiles de l'année
  mosaic_an <- do.call(mosaic, rasters)
  
  # Extraction zonale et agrégation par pays
  uemoa$viirs_sum <- exact_extract(mosaic_an, uemoa, fun = "sum")
  res <- aggregate(viirs_sum ~ GID_0 + COUNTRY, st_drop_geometry(uemoa), sum)
  res$annee <- an
  
  resultats_final <- rbind(resultats_final, res)
  cat(sprintf("  OK\n"))
}

# --- Sauvegarde sécurisée ---
if (nrow(resultats_final) == 0) {
  stop("Aucune extraction n'a pu être réalisée. Vérifiez les fichiers .h5 (taille > 10 Mo) et le token NASA.")
}

resultats_final <- resultats_final[, c("annee", "GID_0", "COUNTRY", "viirs_sum")]
resultats_final <- resultats_final[order(resultats_final$annee, resultats_final$GID_0), ]

write.csv(resultats_final, "output/data/viirs_uemoa_2012_2025.csv", row.names = FALSE)
cat(sprintf("Fichier sauvegardé : output/data/viirs_uemoa_2012_2025.csv (%d lignes)\n", nrow(resultats_final)))