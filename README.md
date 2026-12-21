# Adopción de perros y gatos según su edad (R)

Análisis estadístico de los desenlaces del Austin Animal Center (Texas, EE. UU.) entre 2013 y 2025. Queríamos saber si la proporción de animales adoptados cambia según la especie y la edad del animal, y si la diferencia entre perros y gatos es la misma en todas las edades.

Lo hicimos en equipo de 5 para el curso Experimentación Numérica (1EST14), PUCP, 2026-2.

![Efectos principales del modelo final](figures/fig6_efectos.png)

## Pregunta

¿La proporción de adopción difiere según la especie (perro o gato) y la categoría de edad? ¿Hay interacción entre las dos?

Especie y edad son características del animal y nadie las asigna. Por eso esto es un estudio observacional y los resultados se leen como asociaciones, no como causas.

## Datos

- Fuente: [Austin Animal Center Outcomes](https://data.austintexas.gov/Health-and-Community-Services/Austin-Animal-Center-Outcomes-10-01-2013-to-05-05-/9t4d-g238/about_data), portal de datos abiertos de Austin. Las instrucciones de descarga están en [`data/README.md`](data/README.md).
- La base tiene 173 775 registros. Después de los filtros quedan 129 389 y, con un registro por animal, 119 627 animales.
- Respuesta: adopción frente a no adopción (transferencia, eutanasia, muerte). Sacamos los desenlaces que no corresponden a animales disponibles para adopción: Return to Owner, Rto-Adopt, Missing, Lost, Stolen, Relocate, Disposal, los registros sin desenlace y las transferencias Snr/SCRP (gatos esterilizados y devueltos a la calle).
- La edad venía como texto ("2 years", "5 weeks"). La pasamos a años y la agrupamos en cría (< 1), joven (1 a < 3), adulto (3 a < 8) y adulto mayor (≥ 8).

## Diseño

- Factorial 2 × 4 completamente al azar (DCA), de efectos fijos y sin bloques.
- 8 tratamientos (especie × edad), 10 réplicas cada uno: 80 unidades.
- Cada unidad es un grupo de 100 animales de la misma especie y edad, elegidos al azar y sin reemplazo. La respuesta es Y = proporción adoptada en el grupo.
- Usamos 8000 animales en total (1000 por tratamiento), ninguno en dos grupos. `set.seed(123)` deja los grupos y el orden de las corridas reproducibles.
- Modelo: Yᵢⱼₖ = μ + αᵢ + βⱼ + (αβ)ᵢⱼ + εᵢⱼₖ

## Resultados

| Fuente | gl | F | p-valor |
|---|---|---|---|
| Especie | 1 | 11,17 | 0,0013 |
| Edad | 3 | 39,56 | 3,2 × 10⁻¹⁵ |
| Especie × Edad | 3 | 1,94 | 0,13 |

- **La edad es lo que más pesa.** Tukey HSD forma tres grupos: {cría 64,1 %, joven 62,7 %} > adulto 58,7 % > adulto mayor 49,5 %. Entre crías y adultos mayores hay 14,6 puntos porcentuales.
- **La especie también importa, aunque menos.** Perros 60,5 % frente a gatos 57,0 %.
- **No hay interacción** (p = 0,13). Las líneas del gráfico de interacción no son paralelas, pero esa diferencia se explica por azar. El modelo final es aditivo (Y ~ Especie + Edad), con R² = 0,625.
- Según el modelo final, el grupo con más adopción esperada es perro cría (65,8 %) y el de menos es gato adulto mayor (47,7 %).
- **Supuestos:** no hay evidencia en su contra. Shapiro-Wilk p = 0,94; Levene p = 0,71; Bartlett p = 0,30; Durbin-Watson p = 0,71. Por eso el ANOVA se hizo sobre la proporción sin transformar.
- **El tiempo:** la adopción subió de 50,9 % (2013-2016) a 70,5 % (2023-2025). Ajustando por la fecha media de cada grupo (ANCOVA) o por periodo (regresión logística con los 8000 animales), las diferencias por especie y edad se mantienen casi iguales. Por ejemplo, el OR gato vs perro pasa de 0,864 a 0,835.

| | |
|---|---|
| ![Interacción](figures/fig2_interaccion.png) | ![Tukey](figures/fig4_tukey.png) |

## Limitaciones

- Son asociaciones. Raza, tamaño, salud, comportamiento, tiempo en el refugio o políticas del refugio no se midieron y podrían explicar parte de las diferencias.
- El tiempo no se controló con bloques. Probamos bloquear por periodo, pero los gatos adultos mayores solo tienen 2454 registros y no alcanzaban para 10 grupos de 100 en cada bloque. Lo cubrimos con el muestreo y las verificaciones de la sección 11.1 del script.
- Los resultados valen para perros y gatos del Austin Animal Center entre 2013 y 2025.
- Para saber si una estrategia concreta (por ejemplo, destacar la publicación de un animal mayor) sube la adopción, haría falta un experimento que la asigne al azar.

## Mi parte

En un equipo de 5 me encargué de la limpieza y el filtrado de la base en R (conversión de la edad, filtros de desenlace, un registro por animal) y de las tablas y gráficos del informe.

## Cómo correrlo

Necesitas R 4.x. El script instala los paquetes que falten: dplyr, tidyr, readr, stringr, lubridate, ggplot2, car y lmtest.

```bash
# 1. Descarga el CSV a data/ (ver data/README.md)
# 2. Desde la carpeta del repositorio:
Rscript analisis.R
```

El script va en el orden del informe: diseño y orden de corridas, muestreo y cálculo de las 80 proporciones, descriptivos, supuestos, control temporal, ANOVA, Tukey, modelo final y gráficos. Las líneas con `stopifnot()` comprueban los conteos esperados y detienen el script si algo no cuadra.

Salidas:
- `output/matriz_diseno.csv`: las 80 corridas con sus proporciones.
- `figures/`: los 7 gráficos (medias, interacción, residuos, Tukey, cajas, efectos y ajuste).
