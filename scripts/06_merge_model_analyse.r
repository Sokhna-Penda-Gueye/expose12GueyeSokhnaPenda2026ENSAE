# 06_merge_model_analyse.R
# Fusion, modélisation, tests, graphiques (sorties dans output/data/ et output/figures/)

# Chargement des données depuis output/data/
viirs <- read.csv("output/data/viirs_uemoa_2012_2025.csv")
ndvi  <- read.csv("output/data/ndvi_uemoa_2012_2025.csv")
pib   <- read_excel("Data/PIB UEMOA.xlsx")

# Fusion
panel <- merge(viirs, ndvi, by = c("GID_0", "COUNTRY", "annee"))
panel <- merge(panel, pib,  by = c("GID_0", "COUNTRY", "annee"))
panel <- panel[order(panel$GID_0, panel$annee), ]

# Conversion numérique et transformations
panel$viirs_sum   <- as.numeric(panel$viirs_sum)
panel$ndvi_annuel <- as.numeric(panel$ndvi_annuel)
panel$PIB_annuel  <- as.numeric(panel$PIB_annuel)

panel <- panel %>%
  mutate(
    log_pib   = log(PIB_annuel),
    log_viirs = log(viirs_sum),
    ndvi      = ndvi_annuel
  )

# Sauvegarde du panel final
write.csv(panel, "output/data/panel_final.csv", row.names = FALSE)

# ---------- Tests préliminaires ----------
# Corrélation
mat_cor <- cor(panel[, c("log_pib", "log_viirs", "ndvi")], use = "complete.obs")
cat("=== MATRICE DE CORRÉLATION ===\n")
print(round(mat_cor, 3))
png("output/figures/correlation.png")
corrplot(mat_cor, method = "color", type = "upper", addCoef.col = "black", tl.col = "black")
dev.off()

# VIF
mod_vif <- lm(log_pib ~ log_viirs + ndvi, data = panel)
cat("=== TEST VIF ===\n")
vif_val <- vif(mod_vif)
print(vif_val)
write.csv(data.frame(Variable = names(vif_val), VIF = vif_val),
          "output/data/vif.csv", row.names = FALSE)

# Test de Hsiao
N <- length(unique(panel$GID_0))
T <- length(unique(panel$annee))
K <- 2
mod_pool <- lm(log_pib ~ log_viirs + ndvi, data = panel)
mod_fe   <- lm(log_pib ~ log_viirs + ndvi + factor(GID_0), data = panel)
mod_het  <- lm(log_pib ~ factor(GID_0) / (log_viirs + ndvi), data = panel)
RSS1 <- sum(residuals(mod_pool)^2)
RSS2 <- sum(residuals(mod_fe)^2)
RSS3 <- sum(residuals(mod_het)^2)

num1 <- (RSS1 - RSS3) / ((N - 1) * (K + 1))
den  <- RSS3 / (N * T - N * (K + 1))
F1   <- num1 / den
pval1 <- pf(F1, (N - 1)*(K + 1), N*T - N*(K + 1), lower.tail = FALSE)
num2 <- (RSS2 - RSS3) / ((N - 1) * K)
F2   <- num2 / den
pval2 <- pf(F2, (N - 1)*K, N*T - N*(K + 1), lower.tail = FALSE)

hsiao_df <- data.frame(
  Etape = c("Pooled vs Hétérogène", "Effets fixes vs Hétérogène"),
  F = c(F1, F2), p_value = c(pval1, pval2)
)
write.csv(hsiao_df, "output/data/hsiao_test.csv", row.names = FALSE)

# ---------- Mean Group Estimator ----------
pays_list <- unique(panel$GID_0)
coeffs_mg <- data.frame()
for (p in pays_list) {
  d <- na.omit(panel[panel$GID_0 == p, c("log_pib", "log_viirs", "ndvi", "COUNTRY")])
  mod_p <- lm(log_pib ~ log_viirs + ndvi, data = d)
  s <- summary(mod_p)
  coeffs_mg <- rbind(coeffs_mg, data.frame(
    pays = p, country = unique(d$COUNTRY),
    alpha = coef(mod_p)[1], beta_viirs = coef(mod_p)[2], beta_ndvi = coef(mod_p)[3],
    r2 = s$r.squared, r2_adj = s$adj.r.squared,
    stringsAsFactors = FALSE
  ))
}
mg_beta_viirs <- mean(coeffs_mg$beta_viirs)
mg_beta_ndvi  <- mean(coeffs_mg$beta_ndvi)
se_viirs <- sd(coeffs_mg$beta_viirs) / sqrt(nrow(coeffs_mg))
se_ndvi  <- sd(coeffs_mg$beta_ndvi)  / sqrt(nrow(coeffs_mg))

mg_resultats <- data.frame(
  Variable = c("log(VIIRS)", "log(NDVI)"),
  Coefficient = c(mg_beta_viirs, mg_beta_ndvi),
  SE = c(se_viirs, se_ndvi),
  t = c(mg_beta_viirs/se_viirs, mg_beta_ndvi/se_ndvi),
  p = c(2*pt(abs(mg_beta_viirs/se_viirs), nrow(coeffs_mg)-1, lower.tail=FALSE),
        2*pt(abs(mg_beta_ndvi/se_ndvi), nrow(coeffs_mg)-1, lower.tail=FALSE))
)
write.csv(mg_resultats, "output/data/mean_group_results.csv", row.names = FALSE)
write.csv(coeffs_mg, "output/data/coeffs_individuels.csv", row.names = FALSE)

# ---------- Graphique Sénégal ----------
senegal <- na.omit(panel[panel$GID_0 == "SEN", c("annee", "log_pib", "log_viirs", "ndvi", "COUNTRY")])
mod_sen <- lm(log_pib ~ log_viirs + ndvi, data = senegal)
pred_ic <- predict(mod_sen, senegal, interval = "prediction", level = 0.90)
senegal$pib_reel   <- exp(senegal$log_pib)
senegal$pib_predit <- exp(pred_ic[, "fit"])
senegal$pib_low    <- exp(pred_ic[, "lwr"])
senegal$pib_up     <- exp(pred_ic[, "upr"])

MAPE <- mean(abs(senegal$pib_reel - senegal$pib_predit) / senegal$pib_reel * 100)

p <- ggplot(senegal, aes(x = annee)) +
  geom_ribbon(aes(ymin = pib_low, ymax = pib_up), fill = "gray70", alpha = 0.4) +
  geom_line(aes(y = pib_reel, color = "Observé"), linewidth = 1.2) +
  geom_line(aes(y = pib_predit, color = "Prédit"), linewidth = 1.2) +
  geom_point(aes(y = pib_reel, color = "Observé"), size = 2) +
  geom_point(aes(y = pib_predit, color = "Prédit"), size = 2) +
  scale_color_manual(values = c("Observé" = "#1a9641", "Prédit" = "#d7191c")) +
  labs(title = "Sénégal : PIB observé vs prédit (2012-2025)",
       subtitle = paste0("MAPE = ", round(MAPE, 1), "%"),
       x = "Année", y = "PIB (milliards FCFA)") +
  theme_minimal()
ggsave("output/figures/senegal_pib_pred.png", plot = p, width = 8, height = 5)

# ---------- Graphiques supplémentaires (superposés) ----------

# 1. Évolution du NDVI par pays UEMOA (superposé)
p_ndvi <- ggplot(panel, aes(x = annee, y = ndvi_annuel, color = COUNTRY)) +
  geom_line(linewidth = 1.2) +
  geom_point(size = 2) +
  labs(title = "Évolution du NDVI par pays UEMOA (2012-2025)",
       x = "Année", y = "NDVI moyen annuel", color = "Pays") +
  theme_minimal(base_size = 14) +
  theme(legend.position = "bottom")
ggsave("output/figures/ndvi_evolution_superpose.png", plot = p_ndvi, width = 10, height = 6)

# 2. Évolution du PIB par pays UEMOA (superposé)
p_pib <- ggplot(panel, aes(x = annee, y = PIB_annuel, color = COUNTRY)) +
  geom_line(linewidth = 1.2) +
  geom_point(size = 2) +
  labs(title = "Évolution du PIB par pays UEMOA (2012-2025)",
       x = "Année", y = "PIB (milliards FCFA)", color = "Pays") +
  theme_minimal(base_size = 14) +
  theme(legend.position = "bottom")
ggsave("output/figures/pib_evolution_superpose.png", plot = p_pib, width = 10, height = 6)

# 3. Évolution de la luminosité nocturne (VIIRS) par pays UEMOA (superposé)
p_viirs <- ggplot(panel, aes(x = annee, y = viirs_sum, color = COUNTRY)) +
  geom_line(linewidth = 1.2) +
  geom_point(size = 2) +
  labs(title = "Évolution de la luminosité nocturne (VIIRS) par pays UEMOA (2012-2025)",
       x = "Année", y = "Somme de luminosité (nW/cm²/sr)", color = "Pays") +
  theme_minimal(base_size = 14) +
  theme(legend.position = "bottom")
ggsave("output/figures/viirs_evolution_superpose.png", plot = p_viirs, width = 10, height = 6)

cat("Analyse terminée. Tous les résultats sont dans output/data/ et output/figures/\n")
