# Boss 3 de la Historia: ROOTKIT (Agropecuaria)

Fecha: 2026-12-04 · Estado: propuesta aprobada por Johan en el chat; documento escrito para revisión
Sala: `invernadero` (Invernadero, Agropecuaria B-15), escena `scenes/story/fcvt_interior.tscn`.
Referencias de complejidad: MEMORY LEAK (`boss_leak.gd`) y PHISHING (`boss_phishing.gd`, `boss_phishing_fx.gd`).
Rama: `boss-rootkit`, creada desde `boss-phishing` (usa la tabla por sala `ROOM_BOSS` de `fcvt_interior.gd`).

## 1. Intención

Tercer jefe del modo Historia. En el invernadero de Agropecuaria, la corrupción del servidor echó raíces: un ROOTKIT, el malware que se esconde **debajo** del sistema y lo controla sin que lo veas. Acá es literal: una planta cuyo cuerpo verdadero vive **bajo tierra**. Lo que asoma arriba es solo lo que quiere mostrar.

- MEMORY LEAK prueba los **reflejos** y PHISHING la **desconfianza**. ROOTKIT prueba la **detección**: el jugador aprende a encontrar lo que está escondido antes de poder dañarlo.
- Igual de elaborado que los anteriores, pero con un **final propio**: sin choque de puños y sin Sudo (regla de Johan, 2026-12-04: cada jefe tiene un final distinto que sale de lo que el jefe ofrece).

## 2. Objetivos, no objetivos y antiobjetivos

**Objetivos**
- Tres fases que escalan como una escalada de privilegios: USER → ADMIN → ROOT.
- Mecánica propia: el cuerpo visible es un cebo; el núcleo real se mueve bajo el piso.
- Contramecánica con objetos de la sala: la manguera y el tanque de agua revelan raíces.
- Camas de cultivo que se infectan y se recuperan (red de bots).
- Final propio: corte del suelo, persecución por las raíces y tira y afloja para arrancar la raíz principal.
- 1 jugador y cooperativo local. Bot de pruebas en `ztest/rootkit_test.tscn`. Música propia desde el principio (`tools/rootkit_music.py`, al estilo de `leak_music.py` y `phishing_music.py`).

**No objetivos**
- Enemigos comunes de la zona.
- El jefe secreto del bosque (va después, con su propio diseño).

**Antiobjetivos (sería un fracaso aunque funcione)**
- Un jefe que no se encuentra: si el jugador no entiende dónde está el núcleo, frustra. La primera vez que se esconde, la pista (tierra que se mueve, raíces que brillan al regar) se tiene que ver sí o sí, con una línea del sistema.
- Que regar sea obligatorio y aburrido: el agua es la mejor herramienta, no la única. Pegarle al brote visible hace poco daño pero algo, y las camas infectadas también se pueden cortar a golpes.
- Repetir el final de los anteriores (choque de QTE + Sudo y Astra).
- Arte con marcas, logos o personajes reales.

## 3. Encuentro

- En `invernadero` se ve un brote extraño en una de las camas de cultivo (la tierra alrededor tiene grietas que brillan). Al entrar a la zona "Entre camas" empieza el encuentro. Se registra en la tabla `ROOM_BOSS` de `fcvt_interior.gd` (anclaje, radio, fila de retorno, líneas de entrada y revancha, marcador), como hizo Phishing.
- Arena: `scenes/combat/boss_test.tscn` con `boss_kind = "rootkit"`, `story = true`, y arenas pintadas `arena_rootkit.png` (invernadero sano), `arena_rootkit_caos.png` (fase 3: piso roto, enredaderas, vidrio del techo cayendo) y `arena_rootkit_corte.png` (corte del suelo para el final).
- La arena tiene la misma distribución que la sala: camino de concreto al centro, 6 camas de cultivo a los lados (3 y 3), el tanque de agua abajo a la derecha.
- Victoria: guarda `rootkit_beaten` (sin tocar `sudo_beaten`, `leak_beaten` ni `phishing_beaten`), vuelve al invernadero (`FcvtInterior.entry = "rootkit_win"`). Después, hablar junto a la cama = revancha.

## 4. Fases

| Fase | Nombre | Comportamiento | Ataques principales |
| --- | --- | --- | --- |
| 1 | USER | Brote tímido. El núcleo se mueve bajo tierra de cama en cama; el brote asoma en una cama, ataca y se hunde. Enseña a regar. | Latigazo de enredadera; semillas en abanico; asomar por sorpresa bajo el jugador (aviso: tierra que se levanta). |
| 2 | ADMIN | Crece y **infecta las camas** (red de bots). Cada cama infectada ataca sola. | Tomates torreta (disparan a distancia); lechugas que sueltan esporas (zona que frena); raíces que cruzan el camino central (barrido que se salta rodando). |
| 3 | ROOT | Control total. El piso de grava se rompe, enredaderas cierran la salida, cae vidrio del techo (sombras de aviso). El núcleo casi no se esconde pero se protege con la red: hay que cortar raíces para exponerlo. | Raíces gigantes que salen del piso en línea; lluvia de vidrio; capullo que absorbe vida de las camas infectadas (cortarlas lo interrumpe). |

Cambio de fase: animación propia (el brote crece y florece en 1→2; el tallo revienta el piso y abre una flor enorme en 2→3) y la lluvia de fase como los demás jefes. Cambio de fondo a `arena_rootkit_caos` en la fase 3.

## 5. Mecánica propia: EL NÚCLEO ESCONDIDO

- El jefe tiene dos partes: el **brote** (visible, recibe 25 % del daño) y el **núcleo** (bajo tierra, invisible, recibe el daño completo cuando está expuesto).
- El núcleo viaja bajo el piso entre camas. Pistas siempre visibles: la tierra se agrieta y tiembla sobre su camino; las camas donde está parecen "respirar".
- Cuando el núcleo queda **expuesto** (por el agua o al final de ciertos ataques), sale a la superficie unos segundos: bulbo con raíces, vulnerable, daño ×1.
- Primera vez que se esconde: línea del sistema, corta y neutral, por ejemplo *"Lo que ves no es todo: riega la tierra para ver qué hay debajo."*

## 6. Contramecánica: RIEGO (manguera y tanque)

- El jugador recoge la manguera conectada al tanque de agua (interactuar junto al tanque). Mientras la lleva, su ataque especial es un chorro de agua en cono corto. La manguera tiene alcance limitado desde el tanque (se ve la manguera estirada; no se cruza toda la sala).
- El agua moja la tierra: donde hay raíces, la tierra se oscurece y las raíces **brillan** unos segundos (revela el camino del núcleo).
- Regar justo encima del núcleo lo **expone** (sale a la superficie, aturdido 3 s).
- Regar una cama infectada la **limpia** (vuelve a ser tuya y deja de atacar). Las camas también se limpian a golpes, más lento.
- El tanque tiene una carga de agua que se gasta y se recarga sola (unos 12 s de lleno a vacío; los valores se calibran con el bot).
- Cooperativo: lo natural es que uno riegue y el otro pegue; no se fuerza.
- HUD `boss_hud.gd`, nueva clase `Rootkit`: fase, nivel del tanque, camas infectadas (6 iconos).

## 7. Final propio: ARRANCAR DE RAÍZ (sin Sudo)

Un rootkit no se borra desde adentro: hay que arrancarlo de raíz.

1. Al bajar la vida a un umbral en la fase 3, el jefe se hunde por completo y el piso tiembla. La cámara baja: **corte del suelo** (`arena_rootkit_corte`), se ve toda la red de raíces debajo del invernadero, con el núcleo brillando.
2. **Persecución por los túneles**: el jugador baja por un agujero y corre por las raíces (vista lateral del corte, o cenital con el fondo del corte; queda a quien construye dentro de esta idea). El núcleo escapa hacia la raíz principal y deja obstáculos (raíces que se cierran, bolsas de savia). Los fallos dañan pero nunca bajan de 1 PV.
3. **Tira y afloja**: el jugador agarra la raíz principal. QTE de ritmo (pulsar en el tiempo) contra la fuerza del jefe: una barra de tirón que el jefe empuja a su lado. Fallos = la barra retrocede, nunca daño letal. En cooperativo tiran los dos (cada uno su QTE, la barra suma ambos).
4. Al ganar: la cámara sube de golpe y **toda la planta sale del suelo**, gigante, mostrando por primera vez el tamaño real de lo que estaba escondido. Se seca y se deshace en hojas.
5. Cierre: mensaje del sistema *"Integridad del sistema restaurada."* Sin Sudo ni Astra.

## 8. Reutilización del código existente

- QTE (`press`, `hold`, ritmo) de `scripts/combat/epic_fx.gd`; barras de cine y `Epic.grab`.
- Estructura y patrones de `boss_phishing.gd` / `boss_phishing_fx.gd`: `Body` con poses y `atk_phase()`, oscuridad no hace falta, interior a pantalla completa como `WhaleInterior` (para el corte del suelo), reset completo en reintentar y Esc.
- Objetos golpeables por el jugador como las peceras de Phishing y los extintores del leak (para camas y raíces).
- `coop_boss.gd` (objetivo, daño a todos, `victims()`).
- Música: `tools/rootkit_music.py` con el mismo motor; partes `p1`, `p2`, `p3`, `final1` (persecución), `final2` (tira y afloja), `win`, `roar`.
- Recorte: `tools/slice_rootkit_sheets.py` basado en `slice_phishing_sheets.py`.
- **No** se reutilizan `_clash`, el QTE de pedir ayuda, `SudoAlly`, `Astro` ni `AstraOrb`.

## 9. Arte (Codex vía Orca), en orden

| Grupo | Hojas | Contenido |
| --- | --- | --- |
| A | 1 | `boss_rootkit_full.png`: diseño maestro (brote con flor, tallo, núcleo-bulbo con raíces, todo a la vista). Johan elige la versión antes de seguir. |
| B | 4 | Hojas de 8 poses (4x2): `base8` (brote: idle, asomar, hundirse, aturdido), `core8` (núcleo expuesto, aturdido, huye), `atk8` (latigazo, semillas, raíces), `morph8` (crecer, florecer, ROOT, derrota/secarse). |
| C | 3 | `beds8` (camas sanas e infectadas: lechuga/tomate, torreta, espora), `proj8` (semillas, esporas, vidrio, savia, chorro de agua), `props8` (tanque, manguera, grietas, raíces que brillan, raíz principal). |
| D | 3 | Arenas: invernadero sano, invernadero en caos (fase 3), corte del suelo con la red de raíces. |
| E | 1 | Retratos de diálogo (3: neutral, furioso, herido). |

Total: 12 hojas. Prompts: `referencias_animacion/PROMPTS_BOSS_ROOTKIT.md` (generador `tools/gen_prompts_rootkit.py`), checklist `GROKBOT_BOSS_ROOTKIT.md` (la marca Claude). Mismas reglas: fondo menta liso `#A0EFA5`, pixel art SNES, sin texto ni logos, escala del jugador como referencia. Codex genera con imágenes de referencia (la hoja A y el estilo del proyecto).

## 10. Enfoques considerados

- **ROOTKIT, planta con núcleo bajo tierra (elegido)**: mecánica de detección nueva, usa todo lo que la sala tiene (camas, tanque, manguera) y el chiste de "root" se entiende solo.
- WORM / BOTNET (plaga que se propaga): fuerte visualmente, pero la propagación sola es menos legible; quedó como la fase 2 (camas infectadas).
- Cosechadora poseída: se pisa con 0xDEADBEEF, que ya es una máquina agrícola.

## 11. Decisiones tomadas por Claude en la revisión (Johan puede corregirlas)

- **Perder el final**: si el jefe gana el tira y afloja (la barra llega a su lado), el jugador sale despedido, queda con al menos 1 PV y el tira y afloja vuelve a empezar desde la mitad. Si el núcleo escapa en la persecución, la persecución vuelve a empezar desde la entrada del túnel. Nunca se vuelve a la fase 3. Reintentar y Esc resetean todo el final.
- **Ayuda de Sudo (H)**: sigue disponible durante las 3 fases, como en cualquier jefe con la ayuda desbloqueada; queda bloqueada durante el final (como en Phishing). "Sin Sudo" se refiere al final.
- **Arte del final**: sin hojas nuevas. La persecución es **cenital** sobre el fondo del corte (usa los sprites normales del jugador). Se suman a hojas existentes: núcleo huyendo en `core8`; raíz principal agarrada y raíces que se cierran en `props8`; la planta entera arrancada en la última pose de `morph8` (dibujada en grande en código).
- **Manguera**: una sola manguera para la sala; la agarra cualquiera de los dos jugadores (interactuar junto al tanque) y la suelta igual o al rodar lejos del alcance. Mientras la lleva, el especial (K) se reemplaza por el chorro de agua; el ataque normal, rodar y el ultimate siguen igual.
- **Orden y premio**: el encuentro no exige haber vencido a Phishing (igual que Phishing no exige al leak). Vencerlo solo guarda `rootkit_beaten`; no desbloquea nada nuevo.

## 12. Decisiones que quedan para quien construya

- Valores de daño, vida y tiempos (se calibran con el bot y la prueba de Johan).
- Cuántas camas se infectan a la vez por fase.
- El diseño exacto de los obstáculos de la persecución dentro de los límites del punto 7.
