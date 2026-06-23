# master.R
# Projet UEMOA – PIB, VIIRS, NDVI
# À lancer depuis la racine du projet (dossier contenant Data/ et scripts/)

# Création des dossiers de sortie
dir.create("output", showWarnings = FALSE)
dir.create("output/data", showWarnings = FALSE)
dir.create("output/data/Limites_UEMOA", showWarnings = FALSE, recursive = TRUE)
dir.create("output/figures", showWarnings = FALSE)

# 1. Installation et chargement des packages
source("scripts/01_setup_packages.R")

# 2. Construction du shapefile UEMOA corrigé
source("scripts/02_build_shapefile.R")

# 3. Téléchargement des fichiers VIIRS
source("scripts/03_download_viirs.R")

# 4. Extraction zonale VIIRS par année
source("scripts/04_extract_viirs.R")

# 5. Agrégation NDVI annuelle
source("scripts/05_process_ndvi.R")

# 6. Fusion, modélisation et analyse
source("scripts/06_merge_model_analyse.R")

cat("\n=== Projet terminé avec succès ===\n")