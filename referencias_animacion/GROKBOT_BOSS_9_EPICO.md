# TAREA PARA GROKBOT — Boss 9 SUDO, ronda ÉPICA (6 hojas)

Proyecto: `C:\Users\leopo\Documents\Juegos\Godot\prototipo` (rutas relativas a `referencias_animacion/`).
Prompts: `referencias_animacion/PROMPTS_BOSS_9_EPICO.md`. Primera ronda (ya integrada): `GROKBOT_BOSS_9.md`.

## Qué se pide
Que los ataques de SUDO se vean más épicos: una hoja de poses de poder del boss y 5 hojas de efectos animados (8 cuadros cada una, en orden de animación) que reemplazan los efectos que hoy se dibujan con líneas.
- E: poses de poder (1 hoja). **Hacerla primero y avisar**: Johan revisa que siga pareciéndose a él.
- F: efectos animados (5 hojas): rayo verde, explosión de fuego, explosión cósmica, sol con llamarada y estallido digital.

## Reglas clave
- Conversación NUEVA por hoja, adjunta Imagen 1 y luego Imagen 2, pega el prompt completo sin cambios.
- E: mismo SUDO de la hoja aprobada (cara, barba, ropa) y la MISMA estatura que en `boss_sudo_idle_walk8.png`. Clicker en la mano del lado IZQUIERDO de la imagen y reloj en la muñeca del lado DERECHO. Sin efectos dibujados (la energía la pone el código).
- F: los 8 cuadros en orden, todos centrados en el mismo punto y al mismo tamaño, cada uno dentro de su celda sin tocar a los vecinos.
- **Fondo:** `boss_sudo_fx_bolt8` va sobre fondo MAGENTA #FF00FF (el rayo es verde); todas las demás sobre menta #A0EFA5.
- Sin texto, números, símbolos ni logos en ningún lado (el estallido digital es solo de cuadritos, sin letras).
- Si ChatGPT falla 2 veces (cuadros desordenados, cambia el personaje, mete texto), probar Gemini. Si falla otra vez, `[!]` con nota.

## Guardado
`referencias_animacion/_entregas_runway/bosses/<nombre exacto>.png`. Marca `[x]` al guardar; `[!]` con nota si falla. No toques código, `assets/`, `scenes/` ni `scripts/`.

## Progreso


### E · Poses de poder (8 poses, 4x2)
- [x] `boss_sudo_power8.png` — Poses de poder (cargar, gritar, embestida en el aire, golpe al piso, invocar, lanzar, forcejeo y victoria). Misma escala que las poses anteriores.

### F · Efectos animados (8 cuadros cada uno, 4x2, en orden)
- [x] `boss_sudo_fx_bolt8.png` — Rayo verde de Supabase (fondo MAGENTA, no menta).
- [x] `boss_sudo_fx_fire8.png` — Explosión de fuego (supernova, placas tectónicas).
- [x] `boss_sudo_fx_cosmic8.png` — Explosión cósmica (golpe final del ASTRA).
- [x] `boss_sudo_fx_sun8.png` — Sol cargando (1-4) y disparando la llamarada (5-8).
- [x] `boss_sudo_fx_data8.png` — Estallido digital (Cmd+K, aterrizaje del Tab, golpe de Edge Function).

## Notas de grokbot
(resumen al terminar: herramienta usada en cada hoja y qué falló)

Cada hoja se hizo en un chat nuevo, y todos los chats se borraron al terminar.
- E `power8`: se hizo en ChatGPT al segundo intento. En el primero el clicker cambiaba de mano en la pose 3. Johan la aprobó. El menta sale algo más claro (aprox. #8EF1AA).
- F `fx_bolt8`: se hizo en ChatGPT al primer intento, con fondo magenta. Los cuadros 1 a 4 tocan el borde superior y el anillo del cuadro 5 queda muy cerca del borde izquierdo y del cuadro 6.
- F `fx_fire8`: se hizo en ChatGPT al primer intento y no tiene problemas.
- F `fx_cosmic8`: en la primera ronda ChatGPT la sacó 2 veces con fondo blanco y Gemini se negó. En el reintento, ChatGPT volvió a usar fondo blanco y, al pedirle en el mismo chat que lo cambiara a menta, salió bien (aprox. #88F3A0). Los cuadros no tienen todos el mismo tamaño: el 4 es mucho más grande y queda pegado al borde superior.
- F `fx_sun8`: en los 2 intentos de ChatGPT las llamas de los cuadros 6 y 7 invadían la celda vecina, así que se hizo en Gemini (2528x1696, convertida de JPEG a PNG). Al cuadro 5 le falta la llamarada hacia la derecha.
- F `fx_data8`: se hizo en ChatGPT al primer intento. Algunos cuadritos salen huecos y el anillo del cuadro 4 queda muy cerca del borde derecho.

