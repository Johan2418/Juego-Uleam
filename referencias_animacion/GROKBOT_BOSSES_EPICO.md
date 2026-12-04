# TAREA PARA GROKBOT — Ronda ÉPICA de los bosses 1-8 (16 hojas de efectos)

Proyecto: `C:\Users\leopo\Documents\Juegos\Godot\prototipo` (rutas relativas a `referencias_animacion/`).
Prompts: `referencias_animacion/PROMPTS_BOSSES_EPICO.md`.

## Qué se pide
Dos hojas de EFECTOS ANIMADOS por boss (8 cuadros cada una, en orden de animación, rejilla 4x2): el golpe/explosión principal y el efecto del clímax de su duelo final. Reemplazan los efectos dibujados por código. Mismo estilo que los efectos de SUDO (Imagen 1 de cada prompt).

## Reglas clave
- Conversación NUEVA por hoja, adjunta Imagen 1 y luego Imagen 2, pega el prompt completo sin cambios.
- Los 8 cuadros en orden, todos centrados en el mismo punto y al mismo tamaño, cada uno dentro de su celda sin tocar a los vecinos.
- **Fondo:** `boss_deadbeef_fx_toxic8` va sobre fondo MAGENTA #FF00FF (el gas es verde); todas las demás sobre menta #A0EFA5.
- Sin texto, números, símbolos ni logos en ningún lado.
- Si ChatGPT falla 2 veces (cuadros desordenados, mete texto, fondo no plano), probar Gemini. Si falla otra vez, `[!]` con nota.

## Guardado
`referencias_animacion/_entregas_runway/bosses/<nombre exacto>.png`. Marca `[x]` al guardar; `[!]` con nota si falla. No toques código, `assets/`, `scenes/` ni `scripts/`.

## Progreso

### 0xDEADBEEF
- [x] `boss_deadbeef_fx_toxic8.png` — Explosión de gas tóxico verde (impactos fuertes).
- [x] `boss_deadbeef_fx_core8.png` — Explosión del núcleo: chispas rojas, humo y piezas de metal (clímax).

### B.S.O.D.
- [x] `boss_bsod_fx_shock8.png` — Descarga eléctrica azul (impactos fuertes).
- [x] `boss_bsod_fx_pulse8.png` — Latido: onda roja de corazón (clímax, desfibrilación).

### #DIV/0!
- [x] `boss_div0_fx_coins8.png` — Explosión de monedas de oro (impactos fuertes).
- [x] `boss_div0_fx_crash8.png` — Crash: estallido rojo con billetes y vidrio (clímax).

### SYNTAX ERROR
- [x] `boss_syntax_fx_chalk8.png` — Explosión de polvo de tiza blanca (impactos fuertes).
- [x] `boss_syntax_fx_ink8.png` — Salpicadura de tinta roja de corrección (clímax).

### STACK OVERFLOW
- [x] `boss_stack_fx_rubble8.png` — Escombros y polvo de concreto (impactos fuertes).
- [x] `boss_stack_fx_weld8.png` — Chispas de soldadura (clímax, derrumbe).

### 403 FORBIDDEN
- [x] `boss_judge_fx_gavel8.png` — Golpe de mazo: onda dorada (impactos fuertes).
- [x] `boss_judge_fx_seal8.png` — Sello de lacre rojo que estalla (clímax, ¡OBJECIÓN!).

### MISSING TEXTURE
- [x] `boss_tex_fx_glitch8.png` — Estallido glitch magenta y negro (impactos fuertes).
- [x] `boss_tex_fx_marble8.png` — Mármol que se hace pedazos (clímax).

### KERNEL PANIC
- [x] `boss_kp_fx_flame8.png` — Llamarada de flambé (impactos fuertes).
- [x] `boss_kp_fx_static8.png` — Estática de TV: sin señal (clímax, corte).

## Notas de grokbot
Ronda completa: 16/16 guardadas en `_entregas_runway/bosses/`.

- `boss_deadbeef_fx_toxic8`: Gemini. ChatGPT falló 2 veces porque devolvía fondo blanco en lugar de magenta. Gemini lo sacó en magenta en un solo chat, aunque no a partir del prompt completo: la imagen salió de una petición corta mandada en el mismo chat. Los intentos fallidos están en el box, no en el proyecto.
- `boss_deadbeef_fx_core8`: ChatGPT, 1 intento.
- `boss_bsod_fx_shock8`, `boss_bsod_fx_pulse8`, `boss_div0_fx_crash8`, `boss_syntax_fx_chalk8`, `boss_stack_fx_weld8`, `boss_tex_fx_glitch8`: ChatGPT, 1 chat. Salieron con fondo blanco y se corrigieron con un mensaje de seguimiento en el mismo chat.
- `boss_div0_fx_coins8`, `boss_syntax_fx_ink8`, `boss_stack_fx_rubble8`, `boss_judge_fx_gavel8`, `boss_judge_fx_seal8`, `boss_tex_fx_marble8`, `boss_kp_fx_flame8`, `boss_kp_fx_static8`: ChatGPT, 1 intento.
- El menta sale un poco más claro que #A0EFA5. En shock8 y chalk8, uno de los cuadros de la fila de abajo queda cerca del borde izquierdo, pero sin salirse.
- Se borraron todos los chats de imagen.
