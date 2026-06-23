# 02_build_shapefile.R
# Fusion, correction et sauvegarde du shapefile UEMOA

dossier_shp <- "Data/shapfiles"

ben <- st_read(file.path(dossier_shp, "gadm41_BEN_0.shp"))
bfa <- st_read(file.path(dossier_shp, "gadm41_BFA_0.shp"))
civ <- st_read(file.path(dossier_shp, "gadm41_CIV_0.shp"))
gnb <- st_read(file.path(dossier_shp, "gadm41_GNB_0.shp"))
mli <- st_read(file.path(dossier_shp, "gadm41_MLI_0.shp"))
ner <- st_read(file.path(dossier_shp, "gadm41_NER_0.shp"))
sen <- st_read(file.path(dossier_shp, "gadm41_SEN_0.shp"))
tgo <- st_read(file.path(dossier_shp, "gadm41_TGO_0.shp"))

uemoa <- rbind(ben, bfa, civ, gnb, mli, ner, sen, tgo)

# Correction des géométries invalides
uemoa_corrige <- st_make_valid(uemoa)
uemoa_corrige <- st_cast(uemoa_corrige, "POLYGON")

# Sauvegarde dans output/data/Limites_UEMOA
st_write(uemoa_corrige, "output/data/Limites_UEMOA/uemoa_corrige.shp", delete_layer = TRUE)
cat("Shapefile corrigé sauvegardé dans output/data/Limites_UEMOA\n")