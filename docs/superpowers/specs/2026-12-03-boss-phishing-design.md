# Boss 2 de la Historia: PHISHING (Ciencias del Mar)

Fecha: 2026-12-03 · Estado: borrador para aprobación de Johan
Sala: `lab_bio` (Lab. de biología marina, Ciencias del Mar B-10), escena `scenes/story/fcvt_interior.tscn`.
Referencia de complejidad: MEMORY LEAK (`scripts/combat/boss_leak.gd`, `boss_leak_fx.gd`).

## 1. Intención

Segundo jefe del modo Historia. El laboratorio guardaba en su tanque cilíndrico central a un pez abisal (rape de profundidad, con un señuelo de luz colgando frente a la boca). La corrupción del servidor lo convirtió en un ataque de PHISHING vivo: su luz miente.

- MEMORY LEAK pone a prueba los **reflejos**. PHISHING pone a prueba la **desconfianza**: el jugador aprende a distinguir lo real de lo falso.
- Debe sentirse tan elaborado como el leak: mecánica propia, contramecánica con objetos de la sala, 3 fases con identidad, final con QTE y la ayuda de Sudo, animaciones fluidas.

## 2. Objetivos, no objetivos y antiobjetivos

**Objetivos**
- Tres fases que escalan el concepto: PHISHING → SPEAR PHISHING → WHALING.
- Mecánica de señuelos (objetos falsos) con una pista visual legible.
- Contramecánica con las peceras de la sala (luz bioluminiscente).
- Final dentro de la ballena (mini-arena) y remate con la ayuda de Sudo.
- Funciona en 1 jugador y en cooperativo local.
- Bot de pruebas en `ztest/` como el del leak.

**No objetivos**
- Enemigos comunes de la zona (tarea aparte).
- Música definitiva (se puede generar después con `tools/boss_music.py`).

**Antiobjetivos (sería un fracaso aunque funcione)**
- Señuelos falsos imposibles de distinguir: frustran en lugar de enseñar. La pista tiene que verse en el primer encuentro.
- Oscuridad que impide jugar: en la fase 3 siempre se ve al jugador, al señuelo y a los ataques entrantes.
- Morir de golpe al ser enganchado: el anzuelo castiga, pero no mata desde la vida llena.
- Arte con marcas, logos o personajes reales.

## 3. Encuentro

- En `lab_bio`, al acercarse al tanque cilíndrico central (`tanque_cilindro`, columnas 15–18, filas 11–13) se ve la luz del señuelo moviéndose dentro. Al tocar la zona "Alrededor del tanque" empieza el encuentro.
- Arena: `scenes/combat/boss_test.tscn` con `BossArena.boss_kind = "phishing"`, `story = true` y arenas pintadas `arena_phishing.png` / `arena_phishing_caos.png` (la segunda, inundada y oscura).
- Victoria: guarda `phishing_beaten` y vuelve al lab (`FcvtInterior.entry = "phishing_win"`). Después, hablar junto al tanque = revancha (igual que el leak).

## 4. Fases

| Fase | Nombre | Comportamiento | Ataques principales |
| --- | --- | --- | --- |
| 1 | PHISHING | Escondido en el tanque central; solo se ve su luz. Asoma para morder y se vuelve a esconder. Ventana de daño al asomar. | Mordida desde el tanque; lluvia de burbujas; primeros señuelos. |
| 2 | SPEAR PHISHING | Rompe el vidrio y nada por la sala. La sala se inunda poco a poco (agua hasta los tobillos: −15 % de velocidad). | Mira roja sobre el jugador → anzuelo dirigido (proyectil rápido); embestida; señuelos más frecuentes. |
| 3 | WHALING | Se infla hasta tamaño gigante; las luces del lab se apagan. Visibilidad: radio alrededor de cada jugador + el señuelo + los avisos de ataque. | Tragar en línea recta (aviso); ola de agua; señuelos que imitan la ayuda de Sudo. |

Cambio de fase: animación propia (vidrio que estalla en 1→2; inflarse y apagón en 2→3) y la lluvia de fase, como los demás jefes.

## 5. Mecánica propia: SEÑUELOS

- El jefe suelta objetos falsos que imitan recompensas: corazón, orbe de ultimate, aviso falso de la ayuda de Sudo (H/LT) y un cartel falso de "¡PARRY!".
- **Pista para distinguirlos**: el falso titila a un ritmo distinto (irregular) y proyecta debajo la sombra de un anzuelo. La pista se presenta en el primer señuelo con una línea de Sudo.
- **Agarrar uno falso = ENGANCHADO**: un hilo conecta al jugador con la boca del jefe y lo arrastra. QTE de machacar para cortar el hilo. Si no se corta a tiempo: mordida (daño). Nunca mata desde la vida llena.
- Los objetos reales siguen existiendo (el jefe suelta corazones reales de vez en cuando), así que ignorar todo no es una estrategia gratis.
- En cooperativo, el compañero puede cortar el hilo con un golpe.

## 6. Contramecánica: PECERAS (equivalente a los extintores del leak)

- Las 2 peceras grandes de la arena. Golpear una libera peces bioluminiscentes: **la sala se ilumina** unos segundos.
- Durante la luz: los señuelos falsos quedan expuestos y se deshacen; el jefe queda **ENCANDILADO** (aturdido, recibe daño extra).
- Recarga de cada pecera: unos 12 s (a ajustar, como los 11 s del extintor).
- En la fase 3 a oscuras es la herramienta principal para atacar con seguridad.

## 7. Final: dentro de la ballena

1. En la fase 3, al bajar su vida a un umbral, el jefe traga al jugador (sin morir: igual que el leak, los fallos dejan al menos 1 PV).
2. Cambio de cámara a una mini-arena interior: oscura, con costillas, y con datos robados flotando (contraseñas, tarjetas genéricas sin marcas).
3. El objetivo es el **órgano de luz** (el corazón del señuelo). Las paredes del estómago se cierran poco a poco; los jugos dañan si se tocan.
4. Cooperativo: el compañero queda afuera golpeando las peceras; cada golpe hace que entre luz y frena el cierre del estómago.
5. Al romper el órgano, el jefe escupe al jugador, la sala se ilumina de golpe y empieza el clímax: QTE de choque (como los puños del leak) → QTE "pulsar" AYUDA → aparece Sudo y lo remata. Línea de Sudo propuesta: *"Regla número uno: no hagas clic en el enlace."*

## 8. Reutilización del código existente

- QTE (`hold`, `press`, machacar) de `scripts/combat/epic_fx.gd`.
- Ayuda de Sudo (`scripts/combat/sudo_help.gd`).
- Barra del jefe (`scripts/combat/boss_hud.gd`): nueva clase con indicador de fase, carga de las peceras y nivel de agua.
- Diálogos (`scripts/story/dialogue.gd`) y retratos.
- Animación fluida por tiras y poses de ataque (`Body._draw_sprite`, `ATK_POSE`) del leak.
- Recorte de hojas: nuevo `tools/slice_phishing_sheets.py` basado en `slice_leak_sheets.py`.

## 9. Arte (grokbot o Codex), en orden

| Grupo | Hojas | Contenido |
| --- | --- | --- |
| A | 1 | `boss_phishing_full.png`: diseño maestro del jefe. **Aprobada por Johan (v1).** |
| B | 4 | Hojas de 8 poses (4x2): `base8` (movimiento, esconderse/asomar, aturdido), `atk8` (ataques fases 1-2), `whale8` (fase 3 inflado), `morph8` (cambios de fase y derrota). |
| C | 3 | `lures8` (señuelos reales y falsos), `proj8` (proyectiles y efectos), `props8` (peceras, tanque, órgano de luz, ácido). |
| D | 3 | Arenas: lab normal, lab inundado y a oscuras, interior de la ballena. |
| E | 1 | Retratos de diálogo (3: neutral, furioso, herido). |

Total: 12 hojas. Prompts: `referencias_animacion/PROMPTS_BOSS_PHISHING.md` (generador `tools/gen_prompts_phishing.py`); lista de tareas `GROKBOT_BOSS_PHISHING.md`. Mismas reglas de siempre: fondo menta liso `#A0EFA5`, pixel art SNES, sin texto ni logos, escala del jugador como referencia.

## 10. Enfoques considerados

- **Pez abisal con señuelos (elegido)**: mecánica de lectura nueva, aprovecha las peceras y el tanque de la sala, y el chiste del phishing se entiende solo.
- Kraken con tentáculos que atrapan (tipo DEADLOCK): visualmente fuerte, pero mecánicamente parecido a los agarres de otros jefes.
- Jefe de agua que inunda la sala (tipo BUFFER OVERFLOW): se pisa con STACK OVERFLOW, que ya existe. La inundación quedó como parte de la fase 2.

## 11. Decisiones que quedan para quien construya

- Valores de daño, vida y tiempos exactos (se calibran con el bot y con la prueba de Johan).
- Cuántos señuelos simultáneos por fase.
- El diseño exacto de la mini-arena interior dentro de los límites del punto 7.
