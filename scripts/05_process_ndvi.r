# 05_process_ndvi.R
# Agrégation annuelle NDVI → output/data/ndvi_uemoa_2012_2025.csv

dossier_ndvi <- "Data/NDVI"
fichiers_ndvi <- list.files(dossier_ndvi, pattern = "VNP13A3-002-Statistics.*\\.csv$",
                            full.names = TRUE)
ndvi_complet <- do.call(rbind, lapply(fichiers_ndvi, read.csv, stringsAsFactors = FALSE))

# Shapefile UEMOA corrigé (depuis output/data)
uemoa <- st_read("output/data/Limites_UEMOA/uemoa_corrige.shp")
correspondance <- data.frame(
  aid     = paste0("aid", sprintf("%04d", 1:nrow(uemoa))),
  GID_0   = uemoa$GID_0,
  COUNTRY = uemoa$COUNTRY,
  stringsAsFactors = FALSE
)

ndvi_complet <- merge(ndvi_complet, correspondance, by = "aid")
ndvi_complet$annee <- as.integer(substr(ndvi_complet$Date, 1, 4))

ndvi_final <- ndvi_complet %>%
  group_by(GID_0, COUNTRY, annee, Date) %>%
  summarise(ndvi_mensuel = mean(Median, na.rm = TRUE), .groups = "drop") %>%
  group_by(GID_0, COUNTRY, annee) %>%
  summarise(ndvi_annuel = mean(ndvi_mensuel, na.rm = TRUE), .groups = "drop")

write.csv(ndvi_final, "output/data/ndvi_uemoa_2012_2025.csv", row.names = FALSE)
cat("Fichier sauvegardé : output/data/ndvi_uemoa_2012_2025.csv\n")