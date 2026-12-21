# Datos

El CSV no está en el repositorio porque pesa unos 21 MB. Es público y se descarga del portal de datos abiertos de la ciudad de Austin:

- Conjunto: **Austin Animal Center Outcomes (10/01/2013 to 05/05/2025)**
- Identificador: `9t4d-g238`
- Página: https://data.austintexas.gov/Health-and-Community-Services/Austin-Animal-Center-Outcomes-10-01-2013-to-05-05-/9t4d-g238/about_data

## Cómo descargarlo

1. Entra a la página de arriba y usa **Export → CSV**.
2. Guarda el archivo en esta carpeta con el nombre `9t4d-g238_version_52594.csv`, o cambia el nombre en la línea de `read_csv()` de `analisis.R`.

Usamos la versión 52594 del conjunto (173 775 registros). Si descargas una versión más reciente, los conteos pueden cambiar un poco y los resultados no saldrán idénticos a los del README.

El script acepta las dos formas de nombrar las columnas que tiene la descarga (`animal_id` o `Animal ID`, etc.).
