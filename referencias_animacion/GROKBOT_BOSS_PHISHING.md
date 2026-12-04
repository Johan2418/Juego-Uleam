# TAREA PARA GROKBOT / CODEX — Boss 2 de la HISTORIA: PHISHING (12 hojas)

Proyecto: `C:\Users\leopo\Documents\Juegos\Godot\prototipo` (rutas relativas a `referencias_animacion/`).
Prompts: `referencias_animacion/PROMPTS_BOSS_PHISHING.md`. Generador: `tools/gen_prompts_phishing.py` (no pisa las marcas).
Diseño: `docs/superpowers/specs/2026-12-03-boss-phishing-design.md`.

## Reglas clave
- Conversación NUEVA por hoja; adjunta Imagen 1 y luego Imagen 2; pega el prompt completo sin cambios.
- Fondo menta liso #A0EFA5. Pixel art duro. Sin texto, logos ni marcas.
- Hojas B, C y E en `_entregas_runway/bosses/`; D en `_entregas_runway/arenas/`. Marca `[x]` al guardar; `[!]` con nota si falla.
- `arena_phishing_caos.png` y `arena_phishing_whale.png` usan `arena_phishing.png`: hacerla primero.
- No toques código, `assets/`, `scenes/` ni `scripts/`.

## Progreso

### A · Boss completo
- [x] `boss_phishing_full.png` — aprobada por Johan (v1, generada por Codex).

### B · Poses (hojas de 8 poses, 4x2)
- [x] `boss_phishing_base8.png` — Movimiento base + esconderse/asomar en el tanque + aturdido.
- [x] `boss_phishing_atk8.png` — Ataques de las fases 1 y 2: mordida, lanzar el señuelo como caña, burbujas, arpón, embestida.
- [x] `boss_phishing_whale8.png` — Fase 3 WHALING: inflado gigante.
- [x] `boss_phishing_morph8.png` — Cambios de fase y derrota: romper el vidrio, inflarse, apagón, vencido.

### C · Señuelos, proyectiles y objetos (hojas 4x2, un objeto por celda)
- [x] `boss_phishing_lures8.png` — Señuelos reales y falsos (orden: corazón real, corazón falso, orbe real, orbe falso, retrato de ayuda falso, sombra de anzuelo, hilo con boya, señuelo podrido).
- [x] `boss_phishing_proj8.png` — Proyectiles y efectos (orden: arpón-señuelo, burbuja grande, burbujas chicas, cresta de ola, salpicadura, vidrio roto chico, vidrio roto grande, mandíbula fantasma).
- [x] `boss_phishing_props8.png` — Objetos de la arena (orden: pecera iluminada, pecera apagada, cardumen de luz, tanque entero, tanque roto, órgano de luz, órgano roto, charco de ácido)

### D · Arenas (van en _entregas_runway/arenas/)
- [x] `arena_phishing.png` — El lab de biología marina desde arriba (3/4)
- [x] `arena_phishing_caos.png` — La misma arena INUNDADA y A OSCURAS (fase 3).
- [x] `arena_phishing_whale.png` — Interior de la ballena (mini-arena del final)

### E · Retratos del diálogo
- [x] `phishing_portraits3.png` — 3 bustos 3x1: normal, furioso, herido. Van a assets/sprites/portraits/phishing_<neutral|angry|hurt>.png.

## Notas
- 2026-12-03: arenas D (3/3) generadas por Codex y aceptadas por Claude. `arena_phishing_caos.png` mide 1671 px de ancho (las demás 1672): igualar al integrar.
- 2026-12-03: C (3/3) y E (1/1) generadas por Codex y aceptadas por Claude. En `lures8` el anzuelo de los falsos se ve mucho: el juego puede mostrar solo la sombra y esconder el hilo. Los retratos tienen los anzuelos colgando debajo del corte: recortar al integrar si molesta.
- 2026-12-03: B (4/4) generadas por Codex y aceptadas por Claude con notas: el pez es consistente en las 32 poses. `whale8` NO sale al doble de tamaño (el tamaño de la fase 3 se hace por código, escalando el sprite x2 con filtro nearest); sus poses 5 (coletazo) y 7 (escupir) son débiles. En `atk8` la pose 3 (cerrar mandíbula) y la 5 (lanzar caña) se parecen al reposo: el movimiento se da por código. Burbujas junto a la boca en casi todas las poses: rasgo del diseño, quitar en el recorte si molesta.
