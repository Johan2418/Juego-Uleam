# TAREA PARA GROKBOT — Interiores de la Facultad de Ciencias de la Vida y Tecnologías (13 imágenes)

Proyecto: `C:\Users\leopo\Documents\Juegos\Godot\prototipo`.
Prompts: `referencias_animacion/PROMPTS_ZONAS_FCVT.md`. Planos (solo para que entiendas qué se arma): `referencias_facultad/mapa_historia/plano_interiores.png`.

## Qué se pide
Las piezas de 4 salas: laboratorio de cómputo y auditorio (FACCI), invernadero (Agropecuaria) y laboratorio de biología marina (Ciencias del Mar).
- **A · Pisos (5):** texturas cuadradas que se repiten sin costuras. Llenan TODA la imagen.
- **B · Paredes (4):** tira de la pared del fondo que se repite de lado a lado (sin puertas, ventanas ni carteles).
- **C · Muebles (4 hojas de 8):** muebles y objetos de cada sala sobre fondo menta.

## Reglas clave
- Conversación NUEVA por imagen. Adjunta las imágenes en el orden del prompt y pega el prompt completo sin cambios.
- SIN TEXTO NI LETRAS en ningún lado (pantallas, pizarras y carteles en blanco o con dibujos). Sin personas.
- Mismo estilo que el mapa (Imagen 1 = `edif_facci.png`). Vista 3/4 recta tipo Zelda, NO isométrica.
- Pisos y paredes: si sale un borde, un marco, un mueble o una mancha de luz, rehacer. La pared debe empalmar de izquierda a derecha.
- Hojas C: fondo menta liso, 8 objetos separados que no se toquen.
- Si ChatGPT falla 2 veces, probar Gemini. Si falla otra vez, `[!]` con nota.

## Guardado
`referencias_animacion/_entregas_runway/zonas_fcvt/<nombre exacto>.png`. Marca `[x]` al guardar; `[!]` con nota si falla. No toques código, `assets/`, `scenes/` ni `scripts/`.

## Progreso


### A · Pisos
- [x] `piso_lab.png`
- [x] `piso_alfombra.png`
- [x] `piso_madera.png`
- [x] `piso_grava.png`
- [x] `piso_ceramica.png`

### B · Paredes
- [x] `pared_lab_comp.png`
- [x] `pared_auditorio.png`
- [x] `pared_invernadero.png`
- [x] `pared_lab_bio.png`

### C · Muebles
- [x] `props_lab_comp.png`
- [x] `props_auditorio.png`
- [x] `props_invernadero.png`
- [x] `props_lab_bio.png`

## Notas de grokbot
- 2026-12-02: todas se hicieron en ChatGPT (Plus), con una conversación nueva por imagen, los adjuntos en orden y el prompt sin cambios. Los chats se borraron al terminar. No hay [!].
- Pisos (5): salieron al primer intento y llenan todo el cuadro.
- Paredes (4): las 4 salieron con franjas blancas arriba y abajo. Grokbot las recortó, así que son tiras de 1254 px de ancho por 601-984 px de alto, no cuadradas. Empalman de izquierda a derecha. `pared_lab_comp` es el 2º intento de ChatGPT; Gemini se probó y salió peor.
- Muebles (4 hojas): salieron al primer intento, cada una con 8 objetos separados sobre fondo menta y sin texto. En `props_lab_comp`, el escritorio del profesor trae una silla pegada detrás, dentro del mismo dibujo.
