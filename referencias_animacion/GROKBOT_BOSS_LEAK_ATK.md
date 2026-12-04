# TAREA PARA GROKBOT — MEMORY LEAK ronda 3: animación de cada ataque (20 hojas)

Proyecto: `C:\Users\leopo\Documents\Juegos\Godot\prototipo` (rutas relativas a `referencias_animacion/`).
Prompts: `referencias_animacion/PROMPTS_BOSS_LEAK_ATK.md`. Generador: `tools/gen_prompts_leak_atk.py` (re-ejecutable, no pisa las marcas).

## Qué se pide
Johan vio que el boss se queda en una sola pose mientras lanza cosas. El juego ya lo anima con lo que hay (se prepara, suelta, vuelve a guardia), pero cada ataque necesita sus propios cuadros:
- A: por cada forma, cada ataque en 4 cuadros (PREPARAR → SOLTAR → SEGUIR → GUARDIA), 2 ataques por hoja (rejilla 4x2) o 1 (4x1).
- B: la cúpula verde del escudo de Sudo en el final (8 cuadros).

## Reglas clave
- Conversación NUEVA por hoja, adjunta Imagen 1 y luego Imagen 2, pega el prompt completo sin cambios.
- Hojas A: misma estatura, armas y paleta que la hoja de poses de esa forma (Imagen 1). Todo gris cromado, sin logos. Mirando a la DERECHA.
- Sin proyectiles ni efectos dibujados (el juego los pone): solo el cuerpo.
- Si ChatGPT falla 2 veces (rejilla desordenada, otra estatura, fondo con degradado), probar Gemini. Si falla otra vez, `[!]` con nota.

## Guardado
Todo en `referencias_animacion/_entregas_runway/bosses/`. Marca `[x]` al guardar; `[!]` con nota si falla. No toques código, `assets/`, `scenes/` ni `scripts/`.
Integración (la hace Claude): `tools/slice_leak_sheets.py` → `assets/sprites/bosses/leak/boss_leak_<forma>_<ataque>_0..3.png` y `assets/sprites/bosses/sudo/boss_sudo_fxshield_0..7.png`.

## Progreso

### A · Animación de cada ataque (4 cuadros: preparar, soltar, seguir, guardia)
- [ ] `boss_leak_heroe_atk_tajo_giratorio_rayo_espada.png` — Forma heroe: tajo_giratorio (giro con la espada) · rayo_espada (alza la espada y la apunta lanzando un rayo)
- [ ] `boss_leak_heroe_atk_bumeran_bombas.png` — Forma heroe: bumeran (lanza un bumerán con la mano izquierda) · bombas (lanza bombas por encima)
- [ ] `boss_leak_heroe_atk_fase.png` — Forma heroe: fase (ataque de fase: carga la espada y gira)
- [ ] `boss_leak_agente_atk_cuchillos_viento.png` — Forma agente: cuchillos (abanico de cuchillos con la mano derecha) · viento (impulso rápido hacia adelante)
- [ ] `boss_leak_agente_atk_francotirador_anclas.png` — Forma agente: francotirador (apunta y dispara el rifle) · anclas (lanza anclas que se clavan en el piso)
- [ ] `boss_leak_agente_atk_trampa_fase.png` — Forma agente: trampa (coloca una trampa en el piso) · fase (ataque de fase: tormenta de filos y rifle)
- [ ] `boss_leak_campeon_atk_atadura_kunai.png` — Forma campeon: atadura (lanza una atadura de luz con la varita) · kunai (lanza kunais)
- [ ] `boss_leak_campeon_atk_velo_resplandor.png` — Forma campeon: velo (se cubre de humo y desaparece) · resplandor (alza los brazos y levanta un escudo de gemas)
- [ ] `boss_leak_campeon_atk_singularidad_fisura.png` — Forma campeon: singularidad (atrae con las dos manos hacia un punto) · fisura (martillazo de forja contra el piso)
- [ ] `boss_leak_campeon_atk_carnero_fase.png` — Forma campeon: carnero (invoca un carnero de la forja con el martillo) · fase (ataque de fase: chispa final, rayo enorme con las dos manos)
- [ ] `boss_leak_aguijon_atk_aguja_embestida.png` — Forma aguijon: aguja (lanza la aguja con su hilo) · embestida (embestida con el clavo)
- [ ] `boss_leak_aguijon_atk_seda_descenso.png` — Forma aguijon: seda (gira lanzando seda) · descenso (salta y cae en picada)
- [ ] `boss_leak_aguijon_atk_espiritu_fase.png` — Forma aguijon: espiritu (lanza un espíritu de la mano) · fase (ataque de fase: tormenta de seda)
- [ ] `boss_leak_vengador_atk_martillo_escudo.png` — Forma vengador: martillo (lanza el martillo) · escudo (lanza el escudo)
- [ ] `boss_leak_vengador_atk_rayo_pecho_telarana.png` — Forma vengador: rayo_pecho (dispara un rayo desde el pecho) · telarana (dispara telaraña de la muñeca)
- [ ] `boss_leak_vengador_atk_fase.png` — Forma vengador: fase (ataque de fase: alza el martillo y llama al trueno)
- [ ] `boss_leak_bio_atk_cohete_lengua.png` — Forma bio: cohete (dispara el lanzacohetes) · lengua (latigazo con la lengua)
- [ ] `boss_leak_bio_atk_garra_tentaculos.png` — Forma bio: garra (zarpazo) · tentaculos (clava los tentáculos en el piso)
- [ ] `boss_leak_bio_atk_horda_fase.png` — Forma bio: horda (invoca la horda con los brazos abiertos) · fase (ataque de fase: bombardeo)
### B · Escudo de Sudo (final)
- [ ] `boss_sudo_fx_shield8.png` — Cúpula verde de Sudo que protege al grupo de la lluvia de estrellas (bucle).

## Notas de grokbot
(resumen al terminar: herramienta usada en cada hoja y qué falló)
