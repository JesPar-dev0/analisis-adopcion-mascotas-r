# =====================================================================
# Experimentación Numérica (1EST14) - PUCP 2026-2
# Código completo del estudio: adopción de perros y gatos según edad
# Base: Austin Animal Center Outcomes (01/10/2013 al 05/05/2025)
# =====================================================================

# ---------------------------------------------------------------------
# 0. PAQUETES
# ---------------------------------------------------------------------
paquetes <- c("dplyr", "tidyr", "readr", "stringr", "lubridate",
              "ggplot2", "car", "lmtest")
# ¿Cuáles faltan instalar en esta computadora?
faltan <- paquetes[!paquetes %in% rownames(installed.packages())]
if (length(faltan) > 0) install.packages(faltan)   # instala solo los que faltan

library(dplyr)       # filtrar, agrupar y resumir tablas
library(tidyr)       # crear combinaciones y cambiar la forma de las tablas
library(readr)       # leer archivos CSV
library(stringr)     # trabajar con texto (la edad viene como texto)
library(lubridate)   # trabajar con fechas
library(ggplot2)     # hacer gráficos
library(car)         # prueba de Levene y tablas ANOVA tipo II
library(lmtest)      # prueba de Durbin-Watson

# Carpetas de salida: tablas en output/ y gráficos en figures/
dir.create("output", showWarnings = FALSE)
dir.create("figures", showWarnings = FALSE)

# ---------------------------------------------------------------------
# 8. ORDEN DE EJECUCIÓN DE LAS CORRIDAS (orden al azar)
# ---------------------------------------------------------------------
# crossing() arma todas las combinaciones: 2 especies x 4 edades x 10
# réplicas = 80 filas. Cada fila es una corrida.
diseno <- crossing(
  Especie        = c("Dog", "Cat"),
  Categoria_Edad = c("Cría", "Joven", "Adulto", "Adulto mayor"),
  Replica        = 1:10
)

# Se le pone a cada fila su código de tratamiento (T1 a T8)
diseno <- diseno %>%
  mutate(Tratamiento = case_when(
     Especie == "Dog" & Categoria_Edad == "Cría"         ~ "T1",
     Especie == "Dog" & Categoria_Edad == "Joven"        ~ "T2",
     Especie == "Dog" & Categoria_Edad == "Adulto"       ~ "T3",
     Especie == "Dog" & Categoria_Edad == "Adulto mayor" ~ "T4",
     Especie == "Cat" & Categoria_Edad == "Cría"         ~ "T5",
     Especie == "Cat" & Categoria_Edad == "Joven"        ~ "T6",
     Especie == "Cat" & Categoria_Edad == "Adulto"       ~ "T7",
     Especie == "Cat" & Categoria_Edad == "Adulto mayor" ~ "T8"
  ))

# set.seed(123) fija el azar: así todos obtienen el mismo orden.
set.seed(123)
orden <- diseno %>%
  slice_sample(prop = 1) %>%          # baraja las 80 filas (como un mazo)
  mutate(Corrida = row_number()) %>% # numera del 1 al 80 = orden de ejecución
  select(Corrida, Tratamiento, Especie, Categoria_Edad, Replica)

# Controles: si algo está mal, stopifnot() detiene el código con un error
stopifnot(nrow(orden) == 80)                    # hay 80 corridas
stopifnot(all(table(orden$Tratamiento) == 10)) # 10 por tratamiento
head(orden, 10)   # muestra las 10 primeras (T6-R1, T2-R9, T4-R1, ...)

# ---------------------------------------------------------------------
# 9. EJECUCIÓN DEL EXPERIMENTO Y RECOLECCIÓN DE DATOS
# ---------------------------------------------------------------------

# --- Etapa 1. Cargar la base original ---
base <- read_csv(file.path("data", "9t4d-g238_version_52594.csv"), show_col_types = FALSE)

# La descarga trae los nombres en minúscula; se cambian al formato
# con espacios para que el resto del código funcione igual.
base <- base %>%
  rename(any_of(c(
    `Animal ID`         = "animal_id",
    `Outcome Type`      = "outcome_type",
    `Outcome Subtype` = "outcome_subtype",
    `Animal Type`       = "animal_type",
    `Age upon Outcome` = "age_upon_outcome",
    DateTime            = "datetime"
  )))
n_inicial <- nrow(base)    # cuántos registros tiene la base completa

# --- Etapa 2. Convertir la edad (texto) a años ---
# Ejemplo: "3 months" -> número 3, unidad "months" -> 3/12 = 0,25 años
base <- base %>%
  mutate(
    edad_texto = str_to_lower(str_trim(`Age upon Outcome`)),
    edad_numero = as.numeric(str_match(edad_texto, "^(-?\\d+)")[, 2]),
    unidad       = str_extract(edad_texto, "years?|months?|weeks?|days?"),
    edad_anios = case_when(
      unidad %in% c("year", "years")    ~ edad_numero,
      unidad %in% c("month", "months") ~ edad_numero / 12,
      unidad %in% c("week", "weeks")    ~ edad_numero / 52,
      unidad %in% c("day", "days")      ~ edad_numero / 365,
      TRUE                              ~ NA_real_   # si no se entiende: vacío
    )
  )

# --- Etapa 3. Filtros del estudio ---
desenlaces_excluidos <- c("Return to Owner", "Rto-Adopt", "Missing",
                          "Lost", "Stolen", "Relocate", "Disposal")
filtrados <- base %>%
  filter(
    `Animal Type` %in% c("Dog", "Cat"),              # solo perros y gatos
    !is.na(`Outcome Type`),                          # que tengan desenlace
    !(`Outcome Type` %in% desenlaces_excluidos),     # quita los no válidos
    !(`Outcome Subtype` %in% c("Snr", "SCRP")),      # quita gatos SNR/SCRP
    !is.na(edad_anios), edad_anios >= 0,             # edad válida
    !is.na(`Animal ID`)                              # que tenga código
  )
n_filtrados <- nrow(filtrados)

# --- Etapa 4. Un registro por animal: su ÚLTIMO desenlace válido ---
filtrados <- filtrados %>%
  mutate(fecha = as_datetime(DateTime)) %>%     # respeta la fecha ya leída
  filter(!is.na(fecha)) %>%
  arrange(`Animal ID`, desc(fecha)) %>%         # el más reciente queda primero
  distinct(`Animal ID`, .keep_all = TRUE)       # se queda solo con ese
n_unicos <- nrow(filtrados)

# --- Etapa 5. Categoría de edad ---
filtrados <- filtrados %>%
  mutate(Categoria_Edad = case_when(
     edad_anios < 1 ~ "Cría",          # menos de 1 año
     edad_anios < 3 ~ "Joven",         # de 1 a menos de 3
     edad_anios < 8 ~ "Adulto",        # de 3 a menos de 8
     TRUE           ~ "Adulto mayor"   # 8 años o más
  ))

# --- Etapa 6. Verificar que cada tratamiento tenga al menos 1000 ---
disponibles <- filtrados %>%
  count(`Animal Type`, Categoria_Edad, name = "Disponibles")
cat("Registros base original:   ", n_inicial, "\n")    # 173 775
cat("Registros tras los filtros:", n_filtrados, "\n") # 129 389
cat("Animales únicos:           ", n_unicos, "\n")     # 119 627
print(disponibles)                                     # Tabla 9.1
stopifnot(all(disponibles$Disponibles >= 1000))

# --- Etapa 7. Unidades experimentales: 1000 por tratamiento ---
set.seed(123)
muestra <- filtrados %>%
  group_by(`Animal Type`, Categoria_Edad) %>%       # trabaja por tratamiento
  slice_sample(n = 1000) %>%                        # 1000 al azar, sin reemplazo
  mutate(Replica = rep(1:10, each = 100)) %>%       # los parte en 10 grupos de 100
  ungroup()
stopifnot(!anyDuplicated(muestra$`Animal ID`))      # ningún animal repetido

# --- Etapa 8. Ejecutar las 80 corridas en el orden aleatorio ---
registro <- vector("list", nrow(orden))    # lista vacía para guardar resultados
for (r in seq_len(nrow(orden))) {
  corrida <- orden[r, ]                    # la corrida número r
  grupo <- muestra %>%                     # su grupo de 100 animales
    filter(`Animal Type`    == corrida$Especie,
           Categoria_Edad == corrida$Categoria_Edad,
           Replica          == corrida$Replica)
  registro[[r]] <- corrida %>%
    mutate(Total       = nrow(grupo),                              # 100
           Adoptados = sum(grupo$`Outcome Type` == "Adoption"), # adoptados
           Proporcion = Adoptados / Total)                         # respuesta
}
matriz_diseno <- bind_rows(registro)       # une las 80 filas en una tabla

# --- Etapa 9. Controles y guardado ---
stopifnot(nrow(matriz_diseno) == 80)
stopifnot(all(matriz_diseno$Total == 100))
write_csv(matriz_diseno, file.path("output", "matriz_diseno.csv"))

# Control final: la media de T1 debe ser 0.657
mean(matriz_diseno$Proporcion[matriz_diseno$Tratamiento == "T1"])

# ---------------------------------------------------------------------
# 10. DATOS RECOLECTADOS Y ANÁLISIS PREVIO
# ---------------------------------------------------------------------
# Se pasan los nombres a español y se ordenan los niveles
datos <- matriz_diseno %>%
  mutate(
    Especie = factor(ifelse(Especie == "Dog", "Perro", "Gato"),
                     levels = c("Perro", "Gato")),
    Edad    = factor(Categoria_Edad,
                     levels = c("Cría", "Joven", "Adulto", "Adulto mayor")),
    Y       = Proporcion           # Y = variable respuesta
  )

# 10.2 Verificación de los datos
str(datos)                       # tipo de cada columna
nrow(datos)                      # debe dar 80
colSums(is.na(datos))            # valores vacíos por columna: debe dar 0
datos %>% count(Tratamiento)     # debe dar 10 por tratamiento
unique(datos$Especie)            # Perro, Gato
unique(datos$Edad)               # Cría, Joven, Adulto, Adulto mayor
table(datos$Especie, datos$Edad) # 10 en cada casilla

# Datos recolectados: 80 proporciones (una fila por tratamiento)
tabla_datos <- datos %>%
  select(Tratamiento, Especie, Edad, Replica, Y) %>%
  arrange(Tratamiento, Replica) %>%
  pivot_wider(names_from = Replica, values_from = Y, names_prefix = "R")
print(tabla_datos, width = Inf)

# 10.3 Estadística descriptiva (en %) -> Tabla 10.2
tabla_descriptiva <- datos %>%
  group_by(Tratamiento, Especie, Edad) %>%
  summarise(n        = n(),
            Media    = round(mean(Y) * 100, 1),
            Mediana = round(median(Y) * 100, 1),
            DE_pp    = round(sd(Y) * 100, 2),
            Minimo   = round(min(Y) * 100, 1),
            Maximo   = round(max(Y) * 100, 1),
            Rango_pp = round((max(Y) - min(Y)) * 100, 1),
            .groups = "drop")
print(tabla_descriptiva, width = Inf)

# 10.4 Gráficos -> Figuras 1 y 2

medias <- datos %>%
  group_by(Tratamiento, Especie, Edad) %>%
  summarise(Media = mean(Y), .groups = "drop")      # media de las 10 réplicas

g_medias <- ggplot(medias, aes(x = Tratamiento, y = Media, fill = Especie)) +
  geom_col() +
  geom_text(aes(label = scales::percent(Media, accuracy = 0.1)), vjust = -0.5) +
  scale_fill_manual(values = c(Perro = "#2E5E9E", Gato = "#C2611F")) +
  scale_y_continuous(labels = scales::percent, limits = c(0, 0.8)) +
  labs(title = "Proporción promedio de adopción por tratamiento",
       x = "Tratamiento", y = "Proporción promedio de adopción") +
  theme_minimal()
ggsave(file.path("figures", "fig1_medias.png"), g_medias, width = 9, height = 6, dpi = 300, bg = "white")

g_interaccion <- ggplot(medias,
                         aes(x = Edad, y = Media, color = Especie, group = Especie)) +
  geom_line(linewidth = 1) +
  geom_point(size = 3) +
  scale_color_manual(values = c(Perro = "#2E5E9E", Gato = "#C2611F")) +
  scale_y_continuous(labels = scales::percent) +
  labs(title = "Interacción entre especie y categoría de edad",
       x = "Categoría de edad", y = "Proporción promedio de adopción") +
  theme_minimal()
ggsave(file.path("figures", "fig2_interaccion.png"), g_interaccion, width = 9, height = 6,
       dpi = 300, bg = "white")

# ---------------------------------------------------------------------
# 11. VERIFICACIÓN DE SUPUESTOS -> Tabla 11.1 y Figura 3
# ---------------------------------------------------------------------
# Restricciones "suma = 0" para los efectos (como en el punto 5)
options(contrasts = c("contr.sum", "contr.poly"))

modelo   <- aov(Y ~ Especie * Edad, data = datos)     # modelo inicial (con interacción)
residuos <- residuals(modelo)                          # e = Y - media del tratamiento

sw <- shapiro.test(residuos)                                    # normalidad
lev <- leveneTest(Y ~ Especie * Edad, data = datos,
                  center = median)                              # varianzas
bar <- bartlett.test(Y ~ interaction(Especie, Edad), data = datos) # varianzas
dw <- dwtest(lm(Y ~ Especie * Edad, data = datos),
              order.by = datos$Corrida)                         # independencia

tabla_supuestos <- data.frame(
  Prueba      = c("Shapiro-Wilk", "Levene", "Bartlett", "Durbin-Watson"),
  Estadistico = round(c(sw$statistic, lev$`F value`[1],
                        bar$statistic, dw$statistic), 4),
  p_valor     = round(c(sw$p.value, lev$`Pr(>F)`[1],
                        bar$p.value, dw$p.value), 4)
)
tabla_supuestos$Decision <- ifelse(tabla_supuestos$p_valor < 0.05,
                                   "Se rechaza H0", "No se rechaza H0")
print(tabla_supuestos)

# Figura 3: cuatro gráficos de residuos en una sola imagen
png(file.path("figures", "fig3_residuos.png"), width = 1700, height = 1400, res = 210)
par(mfrow = c(2, 2))                         # 2 filas x 2 columnas
qqnorm(residuos, main = "Q-Q normal de residuos",
       xlab = "Cuantiles teóricos", ylab = "Cuantiles muestrales")
qqline(residuos, col = "red")                # recta de referencia
plot(fitted(modelo), residuos, main = "Residuos vs valores ajustados",
     xlab = "Valores ajustados", ylab = "Residuos")
abline(h = 0, lty = 2)
plot(datos$Corrida, residuos, type = "b", main = "Residuos vs orden de corrida",
     xlab = "Corrida", ylab = "Residuos")
abline(h = 0, lty = 2)
hist(residuos, main = "Histograma de residuos", xlab = "Residuos",
     ylab = "Frecuencia", col = "grey85")
dev.off()                                    # cierra y guarda la imagen

# ---------------------------------------------------------------------
# 11.1 CONTROL DE LA DEPENDENCIA TEMPORAL -> Tablas 11.2 y 11.3
# Usa 'muestra' (etapa 7) y 'datos' (punto 10)
# ---------------------------------------------------------------------
options(contrasts = c("contr.sum", "contr.poly"))
muestra_t <- muestra %>%

  mutate(Especie  = factor(ifelse(`Animal Type` == "Dog", "Perro", "Gato"),
                           levels = c("Perro", "Gato")),
         Edad     = factor(Categoria_Edad,
                           levels = c("Cría", "Joven", "Adulto", "Adulto mayor")),
         anio     = year(fecha),                   # año de salida
         anio_dec = decimal_date(fecha),           # fecha como número (2019.5)
         Periodo = cut(anio, c(2012, 2016, 2019, 2022, 2025),
                        labels = c("2013-2016", "2017-2019",
                                   "2020-2022", "2023-2025")),
         Adoptado = as.integer(`Outcome Type` == "Adoption")) # 1 = sí, 0 = no

# a) Tabla 11.2: % de animales de cada tratamiento en cada periodo
tab_periodo <- table(interaction(muestra_t$Especie, muestra_t$Edad),
                     muestra_t$Periodo)
round(prop.table(tab_periodo, 1) * 100, 1)   # porcentajes por fila
chisq.test(tab_periodo)                      # chi-cuadrado (157,2; gl = 21)
muestra_t %>%                                # adopción en cada periodo
  group_by(Periodo) %>%
  summarise(n = n(), Adopcion = mean(Adoptado))

# b) Fecha media de salida de cada unidad (grupo de 100)
fecha_unidad <- muestra_t %>%
  group_by(Especie, Edad, Replica) %>%
  summarise(anio_medio = mean(anio_dec), .groups = "drop")
datos_t <- datos %>%
  left_join(fecha_unidad, by = c("Especie", "Edad", "Replica"))
summary(datos_t$anio_medio)

# c) Residuos del modelo final frente a la fecha (Tabla 11.3, filas 1 y 2)
datos_t$res <- residuals(aov(Y ~ Especie + Edad, data = datos_t))
cor.test(datos_t$res, datos_t$anio_medio)                      # correlación
dwtest(lm(Y ~ Especie + Edad, data = datos_t),
       order.by = datos_t$anio_medio)                          # DW por fecha

# d) ANCOVA: modelo final + fecha media (Tabla 11.3, filas 3 a 5)
Anova(lm(Y ~ anio_medio + Especie + Edad, data = datos_t), type = 2)

# e) Regresión logística por animal, sin y con el periodo
options(contrasts = c("contr.treatment", "contr.poly")) # compara contra perro/cría
log0 <- glm(Adoptado ~ Especie + Edad, family = binomial, data = muestra_t)
log1 <- glm(Adoptado ~ Especie + Edad + Periodo, family = binomial, data = muestra_t)
Anova(log1, type = 2)
round(cbind(OR_sin_periodo = exp(coef(log0)),
            OR_con_periodo = exp(coef(log1))[names(coef(log0))]), 3)
round(exp(confint.default(log1)), 3)                      # IC 95 %
options(contrasts = c("contr.sum", "contr.poly"))         # vuelve a suma = 0

# ---------------------------------------------------------------------
# 12. PRUEBAS DE HIPÓTESIS -> Tablas 12.1 y 12.2, Figura 4
# ---------------------------------------------------------------------
summary(modelo)       # Tabla 12.1 (ANOVA con interacción)
qf(0.95, 1, 72)       # F de tabla para especie (3,974)
qf(0.95, 3, 72)       # F de tabla para edad e interacción (2,732)

# La interacción no es significativa -> modelo sin interacción
modelo_final <- aov(Y ~ Especie + Edad, data = datos)

tukey <- TukeyHSD(modelo_final)            # comparaciones de a pares
tukey                                      # Tabla 12.2
round(tapply(datos$Y, datos$Edad, mean), 4) # media de cada edad

# Figura 4: intervalos de Tukey (naranja = significativo, gris = no)
tk <- tukey$Edad
y <- nrow(tk):1
colores_tk <- ifelse(tk[, "p adj"] < 0.05, "#C2611F", "grey50")
png(file.path("figures", "fig4_tukey.png"), width = 1800, height = 1000, res = 220)
par(mar = c(4.5, 12, 3, 1))
plot(tk[, "diff"], y, xlim = range(tk[, c("lwr", "upr")], 0),
     yaxt = "n", pch = 16, ylab = "",
     xlab = "Diferencia de medias de la proporción de adopción",
     main = "Tukey HSD al 95 %: categorías de edad")
segments(tk[, "lwr"], y, tk[, "upr"], y, lwd = 2, col = colores_tk)
abline(v = 0, lty = 2)                       # línea del cero
axis(2, at = y, labels = gsub("-", " – ", rownames(tk)), las = 1, cex.axis = 0.8)
dev.off()

# ---------------------------------------------------------------------
# 13. MODELO FINAL Y COEFICIENTES -> Tablas 13.1 y 13.2
# ---------------------------------------------------------------------
summary(modelo_final)                            # Tabla 13.1
qf(0.95, 1, 75)                                  # 3,968
qf(0.95, 3, 75)                                  # 2,727
shapiro.test(residuals(modelo_final))

mean(datos$Y)                                    # mu = 0,58725
model.tables(modelo_final, type = "effects")     # alfa y beta
model.tables(modelo_final, type = "means")       # media de cada nivel
summary(lm(Y ~ Especie + Edad, data = datos))$r.squared   # R2 = 0,625

# Predicciones de ejemplo
predict(modelo_final, newdata = data.frame(Especie = "Perro", Edad = "Cría"))
predict(modelo_final, newdata = data.frame(Especie = "Gato", Edad = "Adulto mayor"))

# ---------------------------------------------------------------------
# 14. EXPLORACIÓN GRÁFICA DE LOS RESULTADOS -> Figuras 5, 6 y 7
# ---------------------------------------------------------------------
colores <- c(Perro = "#2E5E9E", Gato = "#C2611F")

# Figura 5: diagrama de cajas de las 10 réplicas de cada tratamiento
g_cajas <- ggplot(datos, aes(x = Edad, y = Y, fill = Especie)) +
  geom_boxplot(alpha = 0.8, outlier.shape = NA) +
  geom_point(position = position_jitterdodge(jitter.width = 0.1), size = 1) +
  scale_fill_manual(values = colores) +
  scale_y_continuous(labels = scales::percent) +
  labs(title = "Proporción de adopción por especie y categoría de edad",
       x = "Categoría de edad", y = "Proporción de adopción") +
  theme_minimal()
ggsave(file.path("figures", "fig5_cajas.png"), g_cajas, width = 9, height = 6, dpi = 300, bg = "white")

# Figura 6: media de cada nivel con su IC 95 % (usa el CME del modelo final)
CME    <- sum(residuals(modelo_final)^2) / df.residual(modelo_final) # 0,002276
t_crit <- qt(0.975, df.residual(modelo_final))                         # t con 75 gl
ef_especie <- datos %>%
  group_by(Nivel = Especie) %>%
  summarise(Media = mean(Y), n = n()) %>%
  mutate(Nivel = as.character(Nivel), Panel = "Especie", Letra = "")
ef_edad <- datos %>%
  group_by(Nivel = Edad) %>%
  summarise(Media = mean(Y), n = n()) %>%
  mutate(Nivel = as.character(Nivel), Panel = "Categoría de edad",
         Letra = c("a", "a", "b", "c"))           # letras de Tukey (Tabla 12.2)
efectos <- bind_rows(ef_especie, ef_edad) %>%
  mutate(LI = Media - t_crit * sqrt(CME / n),      # límite inferior
         LS = Media + t_crit * sqrt(CME / n),      # límite superior
         Nivel = factor(Nivel, levels = c("Perro", "Gato", "Cría", "Joven",
                                           "Adulto", "Adulto mayor")),
         Panel = factor(Panel, levels = c("Especie", "Categoría de edad")))
g_efectos <- ggplot(efectos, aes(x = Nivel, y = Media, group = 1)) +
  geom_hline(yintercept = mean(datos$Y), linetype = "dashed", color = "grey60") +
  geom_errorbar(aes(ymin = LI, ymax = LS), width = 0.1) +
  geom_line() +
  geom_point(size = 3) +
  geom_text(aes(y = LS, label = Letra), vjust = -0.6, fontface = "bold") +
  facet_wrap(~ Panel, scales = "free_x") +
  scale_y_continuous(labels = scales::percent) +
  labs(title = "Efectos principales del modelo final (media e IC al 95 %)",
       x = NULL, y = "Proporción media de adopción") +
  theme_minimal()
ggsave(file.path("figures", "fig6_efectos.png"), g_efectos, width = 10, height = 5.5, dpi = 300, bg = "white")

# Figura 7: medias observadas (círculos) y valores del modelo final (líneas)
ajustados <- expand.grid(Especie = levels(datos$Especie),
                         Edad    = levels(datos$Edad))
ajustados$Ajustado <- predict(modelo_final, newdata = ajustados)
g_ajuste <- ggplot() +
  geom_line(data = ajustados,
            aes(x = Edad, y = Ajustado, color = Especie, group = Especie),
            linewidth = 1) +
  geom_point(data = medias, aes(x = Edad, y = Media, color = Especie),
             size = 3, shape = 21, fill = "white", stroke = 1.5) +
  scale_color_manual(values = colores) +

  scale_y_continuous(labels = scales::percent) +
  labs(title = "Medias observadas y valores ajustados por el modelo final",
       x = "Categoría de edad", y = "Proporción de adopción") +
  theme_minimal()
ggsave(file.path("figures", "fig7_ajuste.png"), g_ajuste, width = 9, height = 6, dpi = 300, bg = "white")

