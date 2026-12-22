# Adopción de perros y gatos según su edad

Con 119 627 animales del refugio de Austin (Texas), medimos si la probabilidad de que un animal sea adoptado cambia con su especie y su edad. Lo hicimos en R con un diseño factorial 2 × 4 y ANOVA.

Proyecto universitario en equipo de 5 (PUCP, 2026).

![Efectos principales del modelo final](figures/fig6_efectos.png)

## Qué encontramos

- **La edad pesa más que la especie.** Las crías se adoptan 64,1 % de las veces y los animales de 8 años o más, 49,5 %: 14,6 puntos de diferencia.
- **Los gatos se adoptan 3,5 puntos menos que los perros** (57,0 % frente a 60,5 %).
- **La diferencia entre perros y gatos es parecida en todas las edades** (interacción no significativa, p = 0,13).
- Para un refugio, lo útil es dar más difusión a los animales mayores, sobre todo a los gatos.

| Fuente | gl | F | p-valor |
|---|---|---|---|
| Especie | 1 | 11,17 | 0,0013 |
| Edad | 3 | 39,56 | 3,2 × 10⁻¹⁵ |
| Especie × Edad | 3 | 1,94 | 0,13 |

![Interacción entre especie y edad](figures/fig2_interaccion.png)

## Mi parte

Hice la limpieza de datos en R, el análisis descriptivo y el ANOVA. En la limpieza apareció un error que cambiaba el resultado: el script se quedaba con el primer desenlace de cada animal en lugar del último. Al corregirlo cambió el número de adoptados en 77 de las 80 corridas.

## Cómo verlo

- [Presentación](presentacion/index.html): 20 diapositivas en HTML. Descárgala y ábrela en el navegador; se avanza con las flechas.
- [Matriz de diseño](resultados/matriz_diseno.csv): las 80 corridas con su proporción de adopción.
- Para correr el análisis necesitas R 4.x. Descarga el CSV como dice [`data/README.md`](data/README.md) y ejecuta:

```bash
Rscript analisis.R
```

El script instala los paquetes que falten y deja la matriz en `output/` y los 7 gráficos en `figures/`.

## Detalle del análisis

<details>
<summary>Datos</summary>

- Fuente: [Austin Animal Center Outcomes](https://data.austintexas.gov/Health-and-Community-Services/Austin-Animal-Center-Outcomes-10-01-2013-to-05-05-/9t4d-g238/about_data), portal de datos abiertos de Austin. Las instrucciones de descarga están en [`data/README.md`](data/README.md).
- La base tiene 173 775 registros. Después de los filtros quedan 129 389 y, con un registro por animal, 119 627 animales.
- Respuesta: adopción frente a no adopción (transferencia, eutanasia, muerte). Sacamos los desenlaces que no corresponden a animales disponibles para adopción: Return to Owner, Rto-Adopt, Missing, Lost, Stolen, Relocate, Disposal, los registros sin desenlace y las transferencias Snr/SCRP (gatos esterilizados y devueltos a la calle).
- Categorías de edad: cría (< 1 año), joven (1 a < 3), adulto (3 a < 8) y adulto mayor (≥ 8).

</details>

<details>
<summary>Problemas en la limpieza y cómo se resolvieron</summary>

- **Duplicados.** Un mismo animal puede salir del refugio más de una vez, y queríamos quedarnos con su último desenlace. La primera versión usaba `distinct(.fromLast = TRUE)`, pero ese argumento no existe en dplyr: R lo ignoraba y se quedaba con el primer registro. Lo corregimos ordenando por fecha descendente antes de `distinct()`. El cambio movió el número de adoptados en 77 de las 80 corridas.
- **Fechas.** `ymd_hms()` dejaba vacías las fechas registradas exactamente a las 00:00:00. Con `as_datetime()` se recuperaron 204 fechas.
- **Edad en texto.** La columna venía como "2 years", "3 months", "5 weeks" o "10 days". La pasamos a años (meses ÷ 12, semanas ÷ 52, días ÷ 365) y sacamos los registros sin edad o con edad inválida.
- **Nombres de columnas.** La descarga del portal trae `animal_id`, `outcome_type`, etc., en lugar de "Animal ID" u "Outcome Type". El script renombra las columnas al inicio para aceptar los dos formatos.

El script tiene controles con `stopifnot()` que lo detienen si algo no cuadra: que haya al menos 1000 animales disponibles por tratamiento, que ningún animal se repita, que haya 80 corridas con 10 réplicas por tratamiento y que cada grupo tenga 100 animales.

</details>

<details>
<summary>Diseño del experimento</summary>

- Factorial 2 × 4 completamente al azar (DCA), de efectos fijos y sin bloques.
- 8 tratamientos (especie × edad), 10 réplicas cada uno: 80 unidades.
- Cada unidad es un grupo de 100 animales de la misma especie y edad. La respuesta es Y = proporción adoptada en el grupo.
- Muestreo aleatorio estratificado: 1000 animales al azar y sin reemplazo por tratamiento, 8000 en total, ninguno en dos grupos.
- El orden de las corridas también se sorteó. `set.seed(123)` hace que los grupos y el orden sean reproducibles.
- Modelo: Yᵢⱼₖ = μ + αᵢ + βⱼ + (αβ)ᵢⱼ + εᵢⱼₖ

</details>

<details>
<summary>Supuestos del modelo</summary>

Los residuos del modelo cumplen los tres supuestos, así que no hizo falta transformar la proporción:

| Prueba | Estadístico | p-valor |
|---|---|---|
| Shapiro-Wilk (normalidad) | W = 0,993 | 0,94 |
| Levene (varianzas iguales) | F = 0,651 | 0,71 |
| Bartlett (varianzas iguales) | K² = 8,37 | 0,30 |
| Durbin-Watson (independencia) | DW = 2,138 | 0,71 |

</details>

<details>
<summary>Efecto del tiempo</summary>

La adopción subió de 50,9 % (2013-2016) a 70,5 % (2023-2025), así que revisamos si eso sesgaba los resultados:

- Los residuos no se relacionan con la fecha media de cada grupo (p = 0,29).
- Un ANCOVA con la fecha como covariable mantiene la especie (p = 0,0006) y la edad (p = 2 × 10⁻¹⁰).
- Una regresión logística con los 8000 animales da odds casi iguales con y sin el periodo.

</details>

<details>
<summary>Limitaciones</summary>

- Son asociaciones. Raza, tamaño, salud y otras variables no se midieron y podrían explicar parte de las diferencias.
- Es un solo refugio entre 2013 y 2025, así que los resultados no se pueden extender a otros.
- El tiempo no se controló con bloques. Probamos bloquear por periodo, pero los gatos adultos mayores solo tienen 2454 registros y no alcanzaban para 10 grupos de 100 en cada bloque. Lo cubrimos con el muestreo y las verificaciones de la sección 11.1 del script.

</details>
