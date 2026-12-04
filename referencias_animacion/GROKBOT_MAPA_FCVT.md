# TAREA PARA GROKBOT — Mapa general de la Facultad de Ciencias de la Vida y Tecnologías (18 imágenes)

Proyecto: `C:\Users\leopo\Documents\Juegos\Godot\prototipo`.
Prompts: `referencias_animacion/PROMPTS_MAPA_FCVT.md`. Plano del mapa (solo para que entiendas qué se arma): `referencias_facultad/mapa_historia/plano_fcvt.png`.

## Qué se pide
Las piezas para armar el mapa general del modo Historia (vista de arriba 3/4, estilo A Link to the Past):
- **A · Suelos (7):** texturas cuadradas que se repiten sin costuras (pasto, adoquín rojizo, asfalto, vereda, tierra, huerto, parqueadero). Llenan TODA la imagen.
- **B · Edificios (7):** cada edificio de la facultad SOLO, sobre fondo menta, copiado de su foto real: se ve el techo desde arriba y la fachada del frente con su puerta.
- **C · Objetos (4 hojas de 8):** árboles y jardineras, bancas con techito / astas / faroles, autos, cercas y bordes.

## Reglas clave
- Conversación NUEVA por imagen. Adjunta las imágenes en el orden que dice el prompt y pega el prompt completo sin cambios.
- SIN TEXTO NI LETRAS en ningún lado (ni el nombre de la facultad en la fachada). Sin personas.
- Vista 3/4 recta como Zelda: NO isométrica ni girada. En los edificios la puerta debe verse clara, al nivel del suelo.
- Suelos: si la textura tiene un objeto grande en medio, un borde, un marco o una mancha de luz, rehacer.
- Edificios y objetos: fondo menta (#A0EFA5) liso y con margen; nada toca los bordes. En las hojas C, objetos separados que no se toquen.
- Si ChatGPT falla 2 veces, probar Gemini. Si falla otra vez, `[!]` con nota.

## Guardado
`referencias_animacion/_entregas_runway/mapa_fcvt/<nombre exacto>.png`. Marca `[x]` al guardar; `[!]` con nota si falla. No toques código, `assets/`, `scenes/` ni `scripts/`.

## Progreso


### A · Suelos
- [x] `suelo_pasto.png`
- [x] `suelo_adoquin.png`
- [x] `suelo_asfalto.png`
- [x] `suelo_vereda.png`
- [x] `suelo_tierra.png`
- [x] `suelo_huerto.png`
- [x] `suelo_parqueo.png`

### B · Edificios
- [x] `edif_ciencias_mar.png`
- [x] `edif_agropecuaria.png`
- [x] `edif_cesecca.png`
- [x] `edif_facci.png`
- [x] `edif_biblioteca.png`
- [x] `edif_invernadero.png`
- [x] `edif_comedor.png`

### C · Objetos
- [x] `props_arboles.png`
- [x] `props_plaza.png`
- [x] `props_autos.png`
- [x] `props_bordes.png`

## Notas de grokbot
- 2026-12-02: las 18 imágenes se generaron en ChatGPT (Plus), una conversación nueva por imagen, con los adjuntos en orden y el prompt sin cambios. Todas pasaron al primer intento; no hizo falta Gemini ni hay [!]. Los chats se borraron después de descargar.
- Suelos: en una vista 2x2 no se notan costuras. `suelo_adoquin` quedó en hilera simple, no en espiga. En `suelo_tierra` las hojitas se repiten con un patrón algo visible.
- Edificios: la vista es 3/4 recta, la puerta se ve y no hay texto. `edif_comedor` es el 2º intento, porque el 1º salió de dos pisos con la cara lateral visible. `edif_biblioteca` sale más grande que un "anexo pequeño".
- Objetos: cada hoja tiene 8 piezas separadas en una cuadrícula 4x2, sin texto. Las matrículas de los autos van en blanco.
