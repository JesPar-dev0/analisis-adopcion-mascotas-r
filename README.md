# Adopción de perros y gatos según su edad (R)

Análisis estadístico de los desenlaces del Austin Animal Center (Texas, EE. UU.) entre 2013 y 2025. Queríamos saber si la proporción de animales adoptados cambia según la especie y la edad del animal, y si la diferencia entre perros y gatos es la misma en todas las edades.

Lo hicimos en equipo de 5 para el curso Experimentación Numérica (1EST14), PUCP, 2026-2. Este README resume el informe final del grupo (AA3) y su presentación. El informe no está en el repositorio porque trae los nombres y códigos del equipo.

- [Presentación](presentacion/index.html): 20 diapositivas en HTML. Descarga el archivo y ábrelo en el navegador; se avanza con las flechas del teclado.
- [Matriz de diseño](resultados/matriz_diseno.csv): las 80 corridas con tratamiento, especie, edad, réplica, adoptados y proporción.

![Efectos principales del modelo final](figures/fig6_efectos.png)

## Pregunta

¿La proporción de adopción difiere según la especie (perro o gato) y la categoría de edad? ¿Hay interacción entre las dos?

Especie y edad son características del animal y nadie las asigna. Por eso este es un estudio observacional: los resultados muestran asociaciones, no causas.

## Datos

- Fuente: [Austin Animal Center Outcomes](https://data.austintexas.gov/Health-and-Community-Services/Austin-Animal-Center-Outcomes-10-01-2013-to-05-05-/9t4d-g238/about_data), portal de datos abiertos de Austin. Las instrucciones de descarga están en [`data/README.md`](data/README.md).
- La base tiene 173 775 registros. Después de los filtros quedan 129 389 y, con un registro por animal, 119 627 animales.
- Respuesta: adopción frente a no adopción (transferencia, eutanasia, muerte). Sacamos los desenlaces que no corresponden a animales disponibles para adopción: Return to Owner, Rto-Adopt, Missing, Lost, Stolen, Relocate, Disposal, los registros sin desenlace y las transferencias Snr/SCRP (gatos esterilizados y devueltos a la calle).
- Categorías de edad: cría (< 1 año), joven (1 a < 3), adulto (3 a < 8) y adulto mayor (≥ 8).

## Problemas en la limpieza y cómo se resolvieron

- **Duplicados.** Un mismo animal puede salir del refugio más de una vez, y queríamos quedarnos con su último desenlace. La primera versión usaba `distinct(.fromLast = TRUE)`, pero ese argumento no existe en dplyr: R lo ignoraba y se quedaba con el primer registro. Lo corregimos ordenando por fecha descendente antes de `distinct()`. El cambio movió el número de adoptados en 77 de las 80 corridas.
- **Fechas.** `ymd_hms()` dejaba vacías las fechas registradas exactamente a las 00:00:00. Con `as_datetime()` se recuperaron 204 fechas.
- **Edad en texto.** La columna venía como "2 years", "3 months", "5 weeks" o "10 days". La pasamos a años (meses ÷ 12, semanas ÷ 52, días ÷ 365) y sacamos los registros sin edad o con edad inválida.
- **Nombres de columnas.** La descarga del portal trae `animal_id`, `outcome_type`, etc., en lugar de "Animal ID" u "Outcome Type". El script renombra las columnas al inicio para aceptar los dos formatos.

El script tiene controles con `stopifnot()` que lo detienen si algo no cuadra: que haya al menos 1000 animales disponibles por tratamiento, que ningún animal se repita, que haya 80 corridas con 10 réplicas por tratamiento y que cada grupo tenga 100 animales.

## Diseño

- Factorial 2 × 4 completamente al azar (DCA), de efectos fijos y sin bloques.
- 8 tratamientos (especie × edad), 10 réplicas cada uno: 80 unidades.
- Cada unidad es un grupo de 100 animales de la misma especie y edad. La respuesta es Y = proporción adoptada en el grupo.
- Muestreo aleatorio estratificado: 1000 animales al azar y sin reemplazo por tratamiento, 8000 en total, ninguno en dos grupos.
- El orden de las corridas también se sorteó. `set.seed(123)` hace que los grupos y el orden sean reproducibles.
- Modelo: Yᵢⱼₖ = μ + αᵢ + βⱼ + (αβ)ᵢⱼ + εᵢⱼₖ

## Resultados

### Descriptivo

La adopción más alta fue la de perros jóvenes (66,5 %) y la más baja la de gatos adultos mayores (48,3 %). La brecha entre perros y gatos fue de 7,6 puntos porcentuales en jóvenes y de solo 0,8 en adultos. La dispersión fue parecida en los 8 tratamientos.

### Supuestos

Los residuos del modelo cumplen los tres supuestos, así que no hizo falta transformar la proporción:

| Prueba | Estadístico | p-valor |
|---|---|---|
| Shapiro-Wilk (normalidad) | W = 0,993 | 0,94 |
| Levene (varianzas iguales) | F = 0,651 | 0,71 |
| Bartlett (varianzas iguales) | K² = 8,37 | 0,30 |
| Durbin-Watson (independencia) | DW = 2,138 | 0,71 |

### ANOVA

| Fuente | gl | F | p-valor |
|---|---|---|---|
| Especie | 1 | 11,17 | 0,0013 |
| Edad | 3 | 39,56 | 3,2 × 10⁻¹⁵ |
| Especie × Edad | 3 | 1,94 | 0,13 |

- **La edad es lo que más pesa.** Tukey HSD forma tres grupos: cría 64,1 % y joven 62,7 % (a) > adulto 58,7 % (b) > adulto mayor 49,5 % (c).
- **La especie también influye, pero menos.** Los gatos se adoptan 3,5 puntos porcentuales menos que los perros (57,0 % frente a 60,5 %).
- **No hay interacción** (p = 0,13). Las líneas del gráfico de interacción no son paralelas, pero esa diferencia se explica por azar.

| | |
|---|---|
| ![Interacción](figures/fig2_interaccion.png) | ![Tukey](figures/fig4_tukey.png) |

### Efecto del tiempo

La adopción subió de 50,9 % (2013-2016) a 70,5 % (2023-2025), así que revisamos si eso sesgaba los resultados:

- Los residuos no se relacionan con la fecha media de cada grupo (p = 0,29).
- Un ANCOVA con la fecha como covariable mantiene la especie (p = 0,0006) y la edad (p = 2 × 10⁻¹⁰).
- Una regresión logística con los 8000 animales da odds casi iguales con y sin el periodo.

### Modelo final

Como la interacción no es significativa, el modelo final es aditivo (Y ~ Especie + Edad), con R² = 0,625 (0,653 con interacción). El perfil con más adopción esperada es perro cría (65,8 %) y el de menos es gato adulto mayor (47,7 %), con 18,1 puntos porcentuales de diferencia.

## Conclusión

La edad pesa más que la especie: entre crías y adultos mayores hay 14,6 puntos porcentuales de diferencia. Para un refugio, lo útil es dar más difusión a los animales de 8 años o más, sobre todo a los gatos. Si se quiere saber si una estrategia concreta funciona (por ejemplo, destacar sus publicaciones), habría que probarla asignándola al azar.

## Limitaciones

- Son asociaciones. Raza, tamaño, salud y otras variables no se midieron y podrían explicar parte de las diferencias.
- Es un solo refugio entre 2013 y 2025, así que los resultados no se pueden extender a otros.
- El tiempo no se controló con bloques. Probamos bloquear por periodo, pero los gatos adultos mayores solo tienen 2454 registros y no alcanzaban para 10 grupos de 100 en cada bloque. Lo cubrimos con el muestreo y las verificaciones de la sección 11.1 del script.

## Mi parte

Me encargué de la limpieza de datos en R, el análisis descriptivo y el ANOVA.

## Cómo correrlo

Necesitas R 4.x. El script instala los paquetes que falten: dplyr, tidyr, readr, stringr, lubridate, ggplot2, car y lmtest.

```bash
# 1. Descarga el CSV a data/ (ver data/README.md)
# 2. Desde la carpeta del repositorio:
Rscript analisis.R
```

El script sigue el orden del informe: diseño y orden de corridas, muestreo y cálculo de las 80 proporciones, descriptivos, supuestos, control temporal, ANOVA, Tukey, modelo final y gráficos.

Salidas:
- `output/matriz_diseno.csv`: las 80 corridas. Es idéntica a [`resultados/matriz_diseno.csv`](resultados/matriz_diseno.csv).
- `figures/`: los 7 gráficos (medias, interacción, residuos, Tukey, cajas, efectos y ajuste).
