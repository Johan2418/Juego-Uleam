# TAREA PARA GROKBOT — Boss 1 de la HISTORIA: MEMORY LEAK (15 hojas)

Proyecto: `C:\Users\leopo\Documents\Juegos\Godot\prototipo` (rutas relativas a `referencias_animacion/`).
Prompts: `referencias_animacion/PROMPTS_BOSS_LEAK.md`. Generador: `tools/gen_prompts_leak.py` (re-ejecutable, no pisa las marcas).

## Qué se pide
MEMORY LEAK es el primer jefe del modo Historia (Lab. de cómputo de la FACCI): un programa que se escapó del servidor y se volvió un humanoide de METAL LÍQUIDO GRIS (homenaje al robot de metal líquido del cine). Copia armas y movimientos de héroes de videojuegos y cómics con su metal, pero NO se convierte en ellos: todo es gris y sin logos.
- A: boss completo (base). Johan lo revisa antes de seguir.
- B: 8 hojas de poses 4x2: base (derretirse/subir), 6 formas (héroe, agente, campeones con Ornn, aguja y clavo, vengador, arma biológica) y la forma definitiva del final.
- C: 3 hojas de objetos (proyectiles, objetos, extintor, puño, zombi).
- D: 2 arenas (lab de cómputo normal y con la dimensión rota).
- E: retratos del diálogo (3).

## Reglas clave
- Conversación NUEVA por hoja, adjunta Imagen 1 y luego Imagen 2, pega el prompt completo sin cambios.
- Imagen 1 de A: guarda la imagen del T-1000 que mandó Johan como `referencias_animacion/bosses/leak_referencia_t1000.png` (solo referencia del metal líquido: NO copiar al actor).
- TODO el boss y sus armas en gris cromado. Sin colores, logos, emblemas ni caras de personajes reales. Las armas se reconocen solo por la FORMA.
- Misma estatura del boss en todas las hojas B (la de `boss_leak_full.png`). Fondo menta liso #A0EFA5. Pixel art duro, sin difuminado. Sin texto.
- Si ChatGPT falla 2 veces (colores, logos, se convierte en el personaje, desordena la rejilla), probar Gemini. Si falla otra vez, `[!]` con nota.

## Guardado
Hojas A, B, C, E en `referencias_animacion/_entregas_runway/bosses/`; D en `_entregas_runway/arenas/`. Marca `[x]` al guardar; `[!]` con nota si falla. No toques código, `assets/`, `scenes/` ni `scripts/`.
Integración (la hace Claude): recorte a `assets/sprites/bosses/leak/boss_leak_<forma>_<pose>.png`, `boss_leak_p_<proyectil>.png`, `boss_leak_extinguisher.png`, `boss_leak_zombie_0/1.png`; arenas a `assets/sprites/arenas/arena_leak(_caos).png`. Mientras no estén, el juego dibuja todo por código.

## Progreso

### A · Boss completo (hacer primero y revisar con Johan)
- [ ] `boss_leak_full.png` — Primera y más importante: las demás hojas copian esta. Imagen 1 = la referencia del metal líquido que mandó Johan (guárdala con ese nombre). Imagen 2 = escala del jugador.
### B · Poses (hojas de 8 poses, 4x2)
- [ ] `boss_leak_base8.png` — Forma base (sin copiar a nadie) + el derretirse y volver a subir.
- [ ] `boss_leak_heroe8.png` — Forma HÉROE DEL BOSQUE (homenaje: el héroe de la espada en el bosque).
- [ ] `boss_leak_agente8.png` — Forma AGENTE TÁCTICO (homenaje: la agente del viento y el tirador elegante).
- [ ] `boss_leak_campeon8.png` — Forma CAMPEONES DE LA GRIETA (homenaje: la maga de luz, la ninja, el caballero de las gemas y el dios de la forja).
- [ ] `boss_leak_aguijon8.png` — Forma AGUJA Y CLAVO (homenaje: la guardiana de la aguja y el pequeño caballero del reino bajo tierra).
- [ ] `boss_leak_vengador8.png` — Forma VENGADOR (homenaje: los superhéroes más llamativos).
- [ ] `boss_leak_bio8.png` — Forma ARMA BIOLÓGICA (homenaje: los monstruos de la mansión y del laboratorio).
- [ ] `boss_leak_legend8.png` — Forma definitiva del final (SIN LÍMITE DE MEMORIA): más grande y musculosa, pelo en punta, aura de llamas plateadas. Para el choque de puños y la lluvia de polvo estelar.
### C · Proyectiles y objetos (hojas 4x2, un objeto por celda)
- [ ] `boss_leak_proj8.png` — Orden: rayo de espada, cuchillo, kunai, aguja, bumerán, escudo redondo, martillo, cohete.
- [ ] `boss_leak_proj8b.png` — Orden: telaraña, alma fantasma, estrella, orbe de luz, carnero de la forja, bala, zombi de metal (2 cuadros caminando).
- [ ] `boss_leak_props8.png` — Orden: extintor CO2 listo, extintor vacío, gota de metal, charco/mancha, puño gigante, bote de CO2, bloque de hielo (congelado), carnero de cuerpo entero.
### D · Arena (va en _entregas_runway/arenas/)
- [ ] `arena_leak.png` — El lab de cómputo de la FACCI visto desde arriba (3/4), como las otras arenas. Imagen 2 = una arena aprobada como guía de encuadre. Si no hay foto del lab, mandar solo la Imagen 2.
- [ ] `arena_leak_caos.png` — La misma arena con la DIMENSIÓN ROTA (fase final): grietas, vacío con estrellas, rayos.
### E · Retrato del diálogo
- [ ] `leak_portraits3.png` — 3 bustos 3x1: normal, atacando (ojos rojos), dañado. Van a assets/sprites/portraits/memory leak_<ánimo>.png.

## Notas de grokbot
(resumen al terminar: herramienta usada en cada hoja y qué falló)
