# Roadmap de Wizards and Guns Survivor

Fangame **sin fines de lucro** de *Wizard with a Gun* (Galvanic / Devolver Digital) en formato *survivor* (Vampire Survivors). El mago pistolero no dispara a mano: **sus armas disparan solas** las balas que cargas en el tambor, en orden, como en el original (cargar el tambor, recargar, pólvoras que modifican las balas). Mismo formato y mismas reglas que MagicCraft Survivors.

## Reglas de desarrollo
- **Actualizador desde el minuto 1**: la 0.1 ya sale con el actualizador por parches (`.pck` desde la rama `builds`, SHA-256, huella nativa y vuelta atrás), ya optimizado con lo aprendido en MagicCraft:
  - parches acumulados sobre la APK base;
  - comprobación al iniciar;
  - el aviso de APK nueva solo cuando cambia el motor.
  - **Desde la 0.10.1, por capas**: cada versión se publica con `tools/hacer_capa.py`, que solo sube lo que cambió (`capa-<versión>.pck`, de KB). Se hace un acumulado nuevo solo si cambian `scripts/core/datos.gd` o `scripts/core/capas.gd`, si hay 40 capas o si se pide. Antes de publicar se pasa `_test/capas.sh`.
- Inspeccionar antes de modificar, conservar lo que funciona y no reconstruir desde cero.
- Una versión a la vez, probada antes de seguir, con pruebas automáticas y bot desde la 0.1 (`_test/todas.sh`).
- Todos los parámetros van en `data/balance.json`; los datos van separados del código.
- Se usan los recursos originales del juego: sprites, esqueletos Spine, datos de armas, balas, pólvoras y enemigos, textos en español y audio. Si falta algo, se usa una alternativa compatible y se documenta.
- **La lógica de las armas es la del original**: tambor con balas en orden, cadencia, recarga, pólvoras, elementos y reacciones. Si el survivor necesita cambiar un número, se cambia en `balance.json`.
- **Tope de seguridad de proyectiles** configurable, para que el móvil no se congele.
- Cada mapa dura 30 minutos (configurable) y es una de las 4 regiones del original. El **reloj del Caos** del original marca el tiempo de la partida.
- **Puro Android** durante el desarrollo: Godot 4.3, APK, controles táctiles, pantalla horizontal y vertical, sin tope de 60 FPS. **El port a PC va al final** (2.1) y después el crossover con MagicCraft Survivors (2.2).
- Actualizaciones por **etapas**: cada versión mete un bloque completo y probado. Desde la 0.10.1 las versiones grandes se parten en etapas más cortas y se ordenan por urgencia (ver «Cómo se ordena»).
- Los archivos originales del cliente (`.assets`, `.bundle`, `.bank`, ejecutables, artbook) **no** se suben al repo; sí los recursos convertidos que el juego usa.
- Cada versión entrega su `CHANGELOG.md`: funcionalidades, sistemas reutilizados, pruebas, errores pendientes y compatibilidad.

## Versiones
| Versión | Contenido | Estado |
|---|---|---|
| **0.0** | **Auditoría** (detalle abajo): Unity 2020.3 **Mono** con el código completo (`WizGun.dll`, motor ECS propio GG*), contenido en Addressables, 64 esqueletos **Spine 4.1**, 19 bancos de audio **FMOD**, textos I2 con **español** | ✅ |
| **0.1** | **Prototipo jugable grande + actualizador desde el primer día**: el Gunmancer original (Spine 4.1 pre-renderizado), **una pistola con tambor** que dispara sola las balas cargadas, con la cadencia, el tambor y la recarga de las 5 pistolas del original; **48 balas reales** de 16 familias con sus efectos; los 9 enemigos del **Imperium** (la primera región del original) con su vida y daño reales; EXP, oro y subida de nivel (bala, mejora de bala, recámara, pistola o encantamiento); élites y jefes a los min 10/20/30 (Madre de los aojatos, Bill y **La Mecantadora**); **actualizador por parches**, opciones básicas y APK firmada | ✅ |
| **0.2** | **Arquitectura para miles de proyectiles + editor de HUD + Opciones completas**: enemigos y balas reciclados (pool), colisiones por lotes con la rejilla, separación de enemigos, tope de balas en Opciones, prueba de estrés y **simulador de balance**; **editor de HUD** con perfiles horizontal y vertical, joystick en toda la pantalla o en una mitad, interfaz a buen tamaño en vertical; Opciones con Gráficos, Sonido, **Guardado** (exportar/importar/borrar) y Actualizador; animaciones de disparar y de daño del Gunmancer y charcos de veneno | ✅ |
| **0.3** | **Armas completas**: las 5 familias del original (pistola, trabuco, carabina, varitralladora y varita cañón) en sus 5 niveles con sus datos reales, más 4 especiales (La Corona Roja, Esquirol, Revientacultos de Fidrow y Wallace); **hasta 3 armas a la vez**, cada una con su tambor; la varita cañón cae y explota; **editor de tambor** (tocar y colocar, mochila y auto-cargar) | ✅ |
| **0.4** | **Balas y pólvoras**: las balas que faltaban (madera, piedra rodante, muro de hielo, bola de metal, delirio, infecciosa y aliento tóxico), las **pólvoras del original** (59 familias jugables de las 89: área, crítico, arcos eléctricos, miedo, veneno, aceite, búsqueda, estelas, velocidad, bumerán, ondas, rotura de hielo, encanto…) con hasta 2 por recámara; **reacciones** del original (aceite + fuego, agua + frío, agua + electricidad, chispa + aceite, romper lo congelado) y estados visibles sobre los enemigos | ✅ |
| **0.5** | **Árboles de investigación del original**: los **11 árboles** del cliente (174 nodos, 305 recetas) con sus reglas, la **arcana** entre partidas, los niveles **«+1» a «+4»** de las balas con los proyectiles originales, la carta de investigación dentro de la partida, los bloqueos del original como opción y prueba de combos con tope de seguridad | ✅ |
| **0.6** | **Objetos**: las 18 pociones (vida, café, regeneración, resistencias, frío y calor, reducir el Caos, teletransporte a la Torre…), los **43 encantamientos** (sombrero, túnica, guantes, botas, amuleto y mochila) como mejoras pasivas, cofres, objetos de un uso y **tienda del Armero** dentro de la partida con venta y recompra | ✅ |
| **0.7** | **HUD e interfaz originales de Wizard with a Gun**: barras, tambor visible con las balas cargadas, iconos de balas, pólvoras y encantamientos, descripciones originales, barra de jefe, pantallas de mejora, pausa, victoria y derrota con su estilo | ✅ |
| **0.8** | **Enemigos**: los 63 del original por región (Wastes, Barren Sea, The Fell, Imperium y Gunslingers), con sus ataques (melé, a distancia, granadas, embestidas, aliento helado), élites con los modificadores de recompensa del original (resistencias, regeneración, invocadores, morteros…) y comportamientos (manadas, los que huyen, ladrones); los 9 del **Caos** (mite, ojo, babosa, emisario, testigo, acechadores) | ✅ |
| **0.9** | **Mapas originales**: las 4 regiones (Frozen Wastes, Barren Sea, The Fell e Imperium) con sus tiles, decorados y biomas de `worldgen`; **eventos** del original: carteles de recompensas, fallas del Caos, fragmentos de mundo, altares de mapa, depósitos de recursos; minimapa con flecha al jefe y dificultad ★ → ★★★★★ | ✅ |
| **0.10** | **Audio y efectos originales**: los 19 bancos **FMOD** convertidos a `.ogg` (música de cada región y de jefes, armas, balas, enemigos, NPC e interfaz); **de MagicCraft 2.1.x**: **HUD por piezas sueltas** (vida, nivel, vida en texto, reloj, cronómetro, bajas y oro se mueven por separado, con flechas de ajuste fino, centrar, imán a guías y «pegar al grupo»), menús que caben en vertical con listas que se arrastran con el dedo, **prueba automática de todas las pantallas en vertical, horizontal y PC** y pestaña **Mod Plus** en Opciones | ✅ |
| **0.10.1** | **URGENTE · Actualizador por capas** (de MagicCraft 2.1.13): cada versión publica solo lo que cambió (KB en lugar de ~66 MB). Datos, texturas y sonidos se aplican sin reiniciar; el código pide reinicio. Si te saltas versiones, bajas solo las capas que faltan. Sin APK nueva: el cargador de capas viaja en el parche. Esta 0.10.1 es la última descarga grande (deja la base) | ✅ |
| 0.10.2 | **Efectos y visibilidad**: partículas originales de balas e impactos (versión ligera para móvil), con estilo Original o Remaster y calidad de partículas (MagicCraft 2.1.8); **auditoría de visibilidad** con capturas de cada objeto, evento, NPC y enemigo (MagicCraft 2.1.1) | ✅ |
| 0.10.3 | **Reto y progresión** (MagicCraft 2.1.4, 2.1.5 y 2.1.11): **tope de daño por segundo a los jefes** (siempre duran un mínimo), dificultad por defecto que sea un reto, economía (oro, arcana y botín) revisada con el bot, y **progresión por orden**: ganar la región anterior abre la siguiente, y cada dificultad abre la siguiente en esa región; **icono y logo** del juego | ✅ |
| **0.11** | **Controles avanzados**: el original es *twin-stick*, así que llega el **apuntado manual** con un segundo joystick (opcional; si no, apuntan solas), esquiva y carrera con su recarga, cambio rápido de arma, botones de pociones, vibración y **mando Bluetooth** | ✅ |
| 0.11.1 | Animaciones del Gunmancer del original que faltaban: voltereta de la esquiva, beber poción y cambio de arma | ✅ |
| 0.11.2 | El Gunmancer con la pose del original de cada arma (6 armas, capas del sistema de apuntado del Spine), teletransporte y emote de victoria | ✅ |
| 0.12 | **Automatización** (MagicCraft 2.1.7 y 2.1.12): pociones automáticas según la situación, mejoras automáticas según tu estilo y **botón flotante AUTO** editable en el HUD y desactivable desde Mod Plus | ✅ |
| **0.13** | **Guardado**: 3 ranuras, respaldo automático, exportar/importar y guardar a mitad de partida (antes de la Torre, para no perder progreso) | ✅ |
| **0.14** | **La Torre I**: la base del original como pantalla de campamento con sus estaciones de fabricación (mesa de carga, mortero, mesa de encantamiento, estación de pociones), **escanear** enemigos y edificios para investigar, y baúl pequeño para lo que sobra al terminar, o venta barata (MagicCraft 2.1.7) | ✅ |
| 0.15 | **La Torre II**: construir y decorar la Torre (versión ligera), recursos de la partida, logros y desbloqueos, tienda permanente | ✅ |
| **0.16** | **Recompensas y desafíos**: el **tablón de recompensas** del original (objetivos con modificadores y botín), desafíos con multiplicador y misiones por mapa | ✅ |
| **0.17** | **El Caos**: el reloj del Caos y sus **niveles de dificultad por fragmento** (el mundo se acaba al llegar a cero y hay que volver a la Torre), las fallas de desafío y de emboscada, la baba del Caos y su resistencia, pociones para reducir el Caos; el Acólito, el Heraldo y las grietas | ✅ |
| **0.18** | **Jefes originales I**: Mechantress (Isa), Orion (el Mago Desquiciado) y Kolanna (la Heredera que Abdicó), cada una con su esqueleto Spine, sus fases y ataques, su sala y su recompensa; minijefes del original (Cazamagos, Snarl, Bill, Jynx, Phrogg, Phibb, Gallows, constructos oscuros y Gunslingers jefe) | ✅ |
| **0.19** | **Jefes originales II**: la Cazadora (Talia), Man-o-War, el jefe del Caos y el **Caos verdadero**; los jefes de evento del Caos | ✅ |
| **0.20** | **NPC e historia I**: Hilda, el Criptomante, el Armero, el Bardo, Barnaby, Faunaby, Darnaby y Marnaby, la Abuela del Fell, el Voidskimmer, el Bartender, el Bárbaro y el mago en ámbar, con los **141 diálogos** en español en **viñeta de cómic** que crece hacia arriba y nunca se sale de la pantalla (MagicCraft 2.1.4) | ✅ |
| 0.21 | **NPC e historia II**: las **16 misiones**, **cinemáticas** con botón Saltar, **jefes encantables** (bala de Encanto) y los finales bueno y malo | ✅ (llegó junto a la 0.20) |
| 0.20.1 | **Pulido de historia y jefes**: marcos de viñeta del original como textura, tareas de cada NPC (chatarra y horno de Hilda, planos del Armero, liberar a Darnaby con el Creasuelos, escaneos de Faunaby, tripulación de Barnaby), voces de los NPC (FMOD), **Snarl, Bill y Jynx** como minijefes propios y los constructos que faltan; revisar el inicio de partida (el bot de 8 min muere a veces entre los minutos 3 y 5) | ✅ |
| **0.22** | **Libros**: los libros del original (49 con texto real; los otros huecos del cliente están vacíos) (alquimista, mago, nigromante, hechicero, brujo), los diarios de Hilda y los carteles de «Se busca», con lector y su receta o bono al leerlos | ✅ |
| 0.22.1 | **Grimorio**: la wiki interna del original (enemigos, jefes, aliados, edificios, Caos) con porcentaje descubierto por escaneo y bonos por completar cada página | ✅ |
| **0.23** | **Contenido restante I**: balas y pólvoras raras (las 30 familias de pólvora que aún no se juegan), recetas especiales y armas de jefe | ✅ |
| 0.23.1 | **Mundo restante**: objetos de procesamiento (vitae, cobalto, carbón) en el Horno, **abismos y puentes** (`region-chasm`), objetos con Spine (plantas recolectables, esqueletos, copa de las magnolias) y eventos del mapa que falten | ✅ |
| 0.23.2 | **Audio restante**: capas de la música del original (noche, combate y Caos, mezcladas como los parámetros de FMOD), sonidos de eventos y de la Torre que falten | ✅ |
| **0.24** | **Modo Sin Fin**: oleadas crecientes del Caos con los grupos de enemigos del original (`chaos-entitytable`), jefe cada 5 oleadas, récord y ranking local | ✅ |
| 0.25 | **Revisión antes de la 1.0**: comparación completa con el original, balance de las 4 regiones y las 5 dificultades con el bot, auditoría de visibilidad con capturas, rendimiento en móvil y acumulado nuevo de capas (pasa a la 2.0: pesaría 170 MB) | ✅ |
| **1.0** | **Versión estable**: las 4 regiones en orden con la Torre entre medias, el **Oculus** y el combate final del original, balance revisado con el bot y pruebas automáticas sin fallos | ✅ |
| 1.0.1 | **Balas visibles**: en el estilo Original la bala solo se pintaba con la partícula del original (casi transparente en varias familias); ahora el cuerpo de la bala va siempre y la partícula encima | ✅ |
| 1.0.2 | **Estilo adaptativo y tienda sola** (de MagicCraft 2.1.15/2.1.20): botón **ADAPT** en la partida (defensa con poca vida, potencia con el jefe, elementos rodeado, combos de elementos del tambor) y compra automática en la forja del Armero sin pausa | ✅ |
| 1.0.3 | **HUD dinámico** en Mod Plus: cambio de arma automático (a la mano la que tiene balas o la más fuerte con jefe), botón de cambio oculto y tambor que solo aparece al recargar, cambiar o cargar. *Movido a la 2.0*: partículas re-renderizadas (necesita el cliente) y actualizador sin límite de 60 s (`actualizador.gd` va en la APK) | ✅ |
| 1.0.4 | **Guía de misión y materiales** (estilo Lineage 2), en Mod Plus: **halo de luz** en el suelo que te lleva al objetivo, **flecha en el borde** con la distancia, **columna de luz** sobre el objetivo y **marca en el minimapa** con la ruta; **materiales clave en orden** (misión activa, luego investigación a medias, luego fabricar y construir) con contador «Vitae 3/8» y **cambio de material con un toque**; **diario de misiones guiado** con las 16 misiones en orden de desbloqueo y cada paso explicado (a quién matar, a quién escanear, qué llevar y a quién), que pasa solo al siguiente; **«Ir solo»**: camina al objetivo, se para a pelear si te rodean y el joystick devuelve el control | ✅ |
| 1.0.5 | **De MagicCraft 2.1.20, por arma** (aquí el personaje es siempre el Gunmancer: lo que cambia es el arma): **entrenamiento permanente en la Torre por familia de arma** (con arcana) con sus **carencias detectadas solas** comparando con la media de las 55 armas (tambor, recarga, cadencia, alcance y dispersión: el trabuco, alcance y tambor; la carabina, recarga y cadencia; la varita cañón, tambor y cadencia; el Esquirol y el Propagaplagas, recarga; el Revientacultos, precisión…), más baratas y con más niveles; y **pasivas del Armero** en la partida (regeneración, recarga, cadencia, alcance, vida…) que suben de precio con cada compra | ✅ |
| 1.0.6 | **Arreglo de la guía**: cada material dice de dónde sale en la región (depósitos, enemigos y minuto, fallas, jefes, procesado en la Torre) o en qué región buscarlo; los que se consiguen aquí van primero y el halo pasa al siguiente si el de turno aún no aparece | ✅ |
| 1.0.7 | **Armas flotantes separadas** del Gunmancer (distancia ajustable en Mod Plus, semitransparentes al cruzar por delante) | ✅ |
| 1.0.8 | **Armas flotantes con profundidad** (detrás del Gunmancer en la mitad de atrás del giro, a los pies por delante), sombra en el suelo, giro más lento y quietas al disparar | ✅ |
| 1.0.9 | **Armería ampliada** (daño, críticos, velocidad de bala, empuje, elemental y balas extra por arma; carencia de daño), **Gunmancer** global (vida, regeneración, armadura, esquiva, dash, velocidad, robo de vida, imán, experiencia y oro) y **pasivas nuevas del Armero** | ✅ |
| 1.0.10 | **Esencia del Caos**: niveles abisales (+2 sobre el tope) y pasivas exclusivas (Tambor sobrecargado, Segundo aliento, Eco del Caos) con aura del Caos | ✅ |
| 1.0.11 | **+50 % de dificultad** (vida de enemigos y jefes y daño ×1,5 en todo) y **fluidez**: suelo más ligero, dibujo por lotes, HUD a 20 Hz, tope de gemas | ✅ |
| 1.0.12 | **Crossover con MagicCraft**: la Reaper jugable (sprites, Guadaña de muerte, serpientes espectrales, Segadora); se desbloquea venciendo al Dios exiliado en ★★★★+ | ✅ |
| 1.1 | **Modo clásico I**: el original *twin-stick* por regiones (explorar y recoger), con las armas y balas del survivor | ⬜ |
| 1.1.1 | **Modo clásico II**: construir en el mundo, la Rueda de cronomancia y volver a la Torre antes de que el Caos acabe con el mundo | ⬜ |
| 1.2 | **Contenido extra del cliente**: los DLC y colaboraciones que trae el juego (Cult of the Lamb, Don't Starve, Invierno, Twitch 2023 y 2024, Bounty of Guns, Gunmancer de lanzamiento y reserva) | ⬜ |
| 1.2.1 | **Los 274 *glamours***: aspectos de sombrero, túnica, botas, guantes, máscara, amuleto, mochila y armas en la Sastrería | ⬜ |
| 2.0 | **Juego completo en Android**: revisión de 0 a 100 contra el original, todos los logros, enciclopedia al 100 % y modo libre; **APK optimizada en espacio** (de MagicCraft 2.1.15): texturas grandes (personajes, enemigos, jefes, mapas, efectos) en WebP con pérdida a calidad 0,85 comprobada con capturas antes/después, interfaz e iconos sin pérdida, APK por debajo de **100 MB** (límite de GitHub) para subirla completa a `builds/apk/`, con el icono en el lanzador; desde esa APK las **capas van directamente sobre la APK** (sin parche grande de base) y el actualizador descarga sin el límite de 60 s (pendiente de la 0.25) | ⬜ |
| **2.1** | **Port a PC (Windows)**, al final del desarrollo: teclado y ratón (apuntado con el ratón, como el original), mando, pantalla completa y resoluciones, opciones gráficas de PC, perfil de HUD de PC y el mismo actualizador; el progreso pasa entre Android y PC con exportar/importar | ⬜ |
| 2.2 | **Crossover con MagicCraft Survivors**: el Gunmancer jugable allí (sus armas como varitas especiales, sus balas como hechizos) y el mago de Magicraft jugable aquí (sus varitas como armas especiales), con una región de cada juego como mapa extra y el mismo actualizador | ⬜ |

## Calendario de actualizaciones (desde la 0.20)
Las versiones salen por **tandas**: cada vez que se pide seguir, sale la tanda siguiente completa (cada versión con sus pruebas, su CHANGELOG y su capa). No hay fechas fijas: el ritmo lo marcas tú.

| Tanda | Versiones | Qué trae |
|---|---|---|
| 1 ✅ | **0.20.1 ✅ · 0.22 ✅ · 0.22.1 ✅** | Pulido de historia y jefes (Snarl, Bill y Jynx; voces y tareas de NPC); los 58 libros; el Grimorio |
| 2 ✅ | **0.23 ✅ · 0.23.1 ✅ · 0.23.2 ✅** | Balas, pólvoras y recetas que faltan; vitae, cobalto, carbón, abismos y puentes; capas de la música |
| 3 ✅ | **0.24 ✅ · 0.25 ✅ · 1.0 ✅** | Modo Sin Fin; revisión completa contra el original y balance; **versión estable** |
| 3.5 | **1.0.1 ✅ · 1.0.2 ✅ · 1.0.3 ✅ · 1.0.4 ✅ · 1.0.5 ✅ · 1.0.6 ✅ · 1.0.7 ✅ · 1.0.8 ✅ · 1.0.9 ✅ · 1.0.10 ✅ · 1.0.11 ✅ · 1.0.12 ✅** | Arreglos y automatización: balas visibles, ADAPT y tienda sola; HUD dinámico, partículas y actualizador; guía de misión y materiales con halo y minimapa; pasivas del Armero y entrenamiento |
| 4 | **1.1 · 1.1.1 · 1.2** | Modo clásico (explorar, construir, la Rueda) y los DLC y colaboraciones |
| 5 | **1.2.1 · 2.0** | Los 274 *glamours*; juego completo en Android con la APK optimizada de menos de 100 MB |
| 6 | **2.1 · 2.2** | Port a PC (Windows) y crossover con MagicCraft Survivors |

Si algo se rompe o frena en el móvil, va una versión de arreglo (0.x.y) antes de la tanda siguiente, como manda «Cómo se ordena».

## Cómo se ordena (desde la 0.10.1)
Las versiones van **por urgencia** y en **etapas cortas**, con una sola cosa grande por versión:
1. Lo que **rompe o frena** la actualización o el juego en el móvil va primero: actualizador por capas, menús, visibilidad.
2. Después, lo que se **nota al jugar**: reto y balance, controles y automatización.
3. Después, lo que **guarda el progreso** antes de añadir más progreso: guardado, y luego la Torre.
4. Al final, el **contenido grande** por partes: Caos, jefes, historia, libros, el resto y el modo Sin Fin.

Cada versión sigue entregando su CHANGELOG, pruebas automáticas, capturas, commit a main y actualización en `builds`.

## Tomado de MagicCraft Survivors 2.1.x (y dónde entra)
Las correcciones 2.1.x de [MagicCraft Survivors](https://github.com/moportor6-art/MagicCraft-Survivors) salieron de jugarlo en el móvil. Aquí se meten en su versión **desde el plan**, en lugar de arreglarlas al final:

| Función en MagicCraft | Aquí | Versión |
|---|---|---|
| 2.1.2 / 2.1.3 HUD por piezas sueltas | Vida, nivel, vida en texto, reloj, cronómetro, bajas, oro (y cada arma cuando haya varias en el HUD) se mueven por separado. Las piezas van pegadas a su grupo hasta que las arrastras | **0.10** ✅ |
| 2.1.2 / 2.1.6 Menús que caben en el móvil | Textos que bajan de línea, nada más ancho que la pantalla y prueba automática de todas las pantallas en vertical, horizontal y PC | **0.10** ✅ |
| 2.1.4 Listas que se arrastran con el dedo | Sin pulsar botones por error al desplazar (investigación, tienda, opciones, tambor, pausa) | **0.10** ✅ |
| 2.1.9 Pestaña Mod Plus | Todo lo que no viene del original (minimapa, FPS, vibración, editor de HUD, dificultad...) en una pestaña de Opciones | **0.10** ✅ |
| 2.1.11 Progresión por orden | Ganar la región anterior abre la siguiente, y la dificultad anterior abre la siguiente | 0.10.3 |
| 2.1.7 Lo que sobra al terminar | Baúl pequeño en la Torre o venta barata, para que no se pierda pero no haga rico al jugador | 0.14 |
| 2.1.13 Actualizador por capas | Solo se descarga lo que cambia; datos, texturas y sonidos sin reiniciar. Sin APK nueva: el cargador viaja en el parche | **0.10.1** ✅ |
| 2.1.7 / 2.1.12 Automatización | Pociones y mejoras automáticas, botón flotante AUTO en el HUD | 0.12 |
| 2.1.15 Tienda sola | Compra automática en la forja del Armero | 1.0.2 ✅ |
| 2.1.20 Pasivas del mercader y entrenamiento de personajes | Pasivas del Armero y entrenamiento en la Torre con carencias marcadas | 1.0.5 |
| 2.1.4 Tope de daño por segundo a jefes | Los jefes siempre duran un mínimo | 0.10.3 |
| 2.1.4 Diálogos en viñeta de cómic | Bocadillo que crece hacia arriba y nunca se sale | 0.20 |
| 2.1.5 Más reto | Dificultad por defecto exigente y economía revisada con el bot | 0.10.3 |
| 2.1.1 Auditoría de visibilidad | Cada versión con arte se revisa con capturas: cada objeto, NPC, evento y enemigo se ve con su sprite | 0.10.2 y regla de cada versión |
| 2.1.8 Partículas originales | Efectos del cliente con estilo Original o Remaster y calidad de partículas | 0.10.2 |
| 2.1.15 APK optimizada en espacio | Texturas grandes en WebP con pérdida (calidad 0,85), interfaz e iconos sin pérdida; APK de menos de 100 MB en GitHub con icono en el lanzador y capas directamente sobre la APK | 2.0 |
| 2.2 Crossover | El Gunmancer en MagicCraft y el mago de Magicraft aquí | 2.2 |

## Plan de las próximas versiones

El plan completo también está en GitHub: un **hito por versión** y, dentro, **issues por bloque de trabajo con su lista de tareas** (etiquetas: armas, balas, objetos, hud, mapas, enemigos, audio, historia, meta, sistema, estabilidad). Se genera desde `tools/roadmap/plan.json` con `python3 tools/roadmap/publicar.py`; al marcar una versión con ✅ en la tabla, el script cierra su hito.

## 0.0 en detalle: auditoría (hecha)
- **Compilación**: Unity **2020.3.48f1**, **Mono**, no IL2CPP.
  - El código se lee completo con ILSpy: `WizGun.dll` (4.140 archivos) y el motor propio de Galvanic (`GGECS`, `GGAI`, `GGWorldGen`, `GGPhys`, `NetCode`).
  - La lógica de armas, balas, IA y generación de mundo se puede copiar fiel.
- **Datos**: en **Addressables** (`StreamingAssets/aa`, 22 bundles) como objetos de datos con nombre:
  - `recipe-bullet-*` (64), `recipe-gun-*` (30), `recipe-powder-*` (89), `recipe-skilltree-*` (354), `recipe-enchantment-*` (43), `recipe-potion-*` (18), `recipe-glamour-*` (274), `recipe-build-*` (220).
  - `bullet-table` y `powder-table` (las tablas de botín por nivel), `lootTable-*`.
  - 173 efectos de estado, 141 diálogos, 16 misiones.
  - `worldgen` (regiones, islas y biomas de las 4 zonas) y `chaos-entitytable` (oleadas del Caos).
- **Enemigos y personajes**:
  - 63 enemigos en la wiki del juego, 9 del Caos, 6 jefes y 14 aliados.
  - 64 esqueletos **Spine 4.1** binarios (`.skel` + `.atlas`). Se **pre-renderizarán a hojas de sprites** con `render.mjs` (adaptado a Spine 4.1), como en MagicCraft.
- **El mago** es un muñeco por piezas: sombrero, túnica, ojos, guantes, botas, máscara, amuleto, mochila y arma, con vista de frente y de espaldas. Hay **1.699 piezas** en `skins`. Se montará con sus piezas originales.
- **Arte**: 3.700 texturas, 4.897 sprites, 209 clips de animación y miles de sistemas de partículas (CFXR).
- **Audio**: 19 bancos **FMOD** (`.bank`, 982 MB) por categoría: música, jefes, armas, balas, enemigos de cada región, NPC e interfaz. Se convierten a `.ogg` comprimido para Android.
- **Textos**: localización **I2** con **español** (y otros 10 idiomas).
- **Móvil**: el original no tiene versión móvil (PC y consolas, con co-op en red). El HUD táctil se hace desde cero con la experiencia de MagicCraft. El co-op en red no entra en el survivor.
- Inventario completo en [`docs/inventario.md`](docs/inventario.md).

## 0.1 en detalle: prototipo jugable grande con actualizador (hecha)
- **Actualizador por parches desde el primer día**: el `.pck` sale de la rama `builds` con:
  - manifiesto con SHA-256;
  - huella nativa (motor y protocolo), para pedir APK nueva solo cuando hace falta;
  - vuelta atrás si un parche no arranca dos veces;
  - comprobación al iniciar.
  - Pestaña **Actualizador** en Opciones, con descarga, progreso y reinicio.
- APK firmada con su propia clave, guardada fuera del repo público.
- El **Gunmancer** original (esqueleto `base-wizard` con su ropa por defecto), con quieto y correr de frente y de espaldas, y muerte.
- **Una pistola con tambor**:
  - dispara sola al enemigo más cercano; cada pulso suelta las balas de todas las recámaras cargadas, en abanico;
  - las balas lentas del original (relámpago, miedo, congelar) se saltan pulsos según su multiplicador de cadencia;
  - tambor, tiempo entre tiros, recarga y alcance de las 5 pistolas del original.
- **48 balas reales** de 16 familias: destrucción, fuego, frío, fuerza, veneno, chispa, relámpago y encanto (niveles I a V), y congeladora, estasis, aterradora, aturdidora, aceite, agua, calma y espinas. Daño sacado de las curvas `NumberTable` del original.
- Los 9 enemigos del **Imperium** (pequeña mecana, aojato, mecaguardián endeble, cría de cabricornio, mecana torreta, saqueador, mecaguardián, cabricornio y mecana constructora), pre-renderizados desde Spine, con su vida y el daño de sus ataques del original; oleadas que crecen con el tiempo.
- **Subida de nivel**: eliges 1 de 3 entre bala nueva, mejora de bala, recámara extra, pistola mejor o encantamiento (10 encantamientos del original).
- Oro, élites (Saqueador jefe de banda y la Mecana de la archimaga) y jefes en los minutos 10, 20 y 30 (Madre de todos los aojatos, Bill y La Mecantadora).
- Pantalla de victoria y derrota con estadísticas.
- Pruebas automáticas y bot desde esta versión.
- **Cambio respecto al plan**: la 0.1 usa el **Imperium** en vez de Frozen Wastes, porque es la **primera región del original** (los enemigos del Imperium son de nivel 1 a 5 y los de Frozen Wastes de 11 a 15). Frozen Wastes llega en la 0.8–0.9 con el resto de regiones.

## 0.2 en detalle: rendimiento, HUD y Opciones (hecha)
- **Rendimiento**:
  - los enemigos y las balas se **reciclan** en lugar de crearse y borrarse;
  - las listas se compactan una vez por cuadro;
  - las balas buscan choques en la rejilla sin crear listas y con clave entera de celda, comprobando un cuadro sí y otro no (a 60 FPS no atraviesan a nadie);
  - el sprite de cada enemigo solo se toca cuando cambia de cuadro;
  - la separación entre enemigos va por celdas.
  - **Resultado** en la prueba de estrés (220 enemigos, tambor de 6 balas nivel V y ~620 balas en pantalla): 3,06 ms por cuadro en la 0.1 y 2,24 ms en la 0.2 (CPU, sin dibujar).
- **Tope de seguridad de balas** configurable en Opciones (200–2.000) y **calidad de efectos** alta o baja.
- **Simulador de balance** (`_test/simulador.gd`): varias partidas con el bot, con victorias, minuto de muerte, duración de cada jefe y nivel final; los valores de `balance.json` se pueden cambiar desde la línea de comandos.
- **Editor de HUD** (desde la pausa), con un perfil horizontal y otro vertical:
  - mueve y escala vida y nivel, tiempo, bajas y oro, pausa, tambor y barra de jefe;
  - preajustes: Compacto, Grande, Zurdo y Mínimo;
  - joystick en toda la pantalla, solo a la izquierda o solo a la derecha.
- En **vertical**, la interfaz usa una base de 720x1280 y ya no sale a la mitad de tamaño.
- **Opciones**:
  - Gráficos: FPS, calidad, tope de balas, números de daño, animación de muerte, decorado, mostrar FPS y vibración;
  - Sonido;
  - **Guardado**: copiar o importar el progreso con un texto `WAG1:`, y borrarlo con confirmación;
  - Actualizador.
- Arreglos de la 0.1:
  - el Gunmancer tiene la animación de **disparar** (retroceso de pistola) y la de **recibir daño** del original;
  - la bala venenosa deja su **charco de veneno**, que suma pilas;
  - la vida de los jefes se ajustó con el simulador.

## 0.3 y 0.4 en detalle: armas, balas y pólvoras (hechas)
- **Armas** (datos reales del cliente):
  - pistola, trabuco (5 perdigones, efecto x0,45), carabina (bala x2 de rápida, efecto x1,75), varitralladora (0,14 s entre tiros, efecto x0,3) y varita cañón (cae en el sitio y explota), cada una en 5 niveles;
  - especiales desde el nivel 18: La Corona Roja, Esquirol, Revientacultos de Fidrow y Wallace.
- **Hasta 3 armas a la vez**: la primera la lleva el Gunmancer en la mano y las demás flotan a su lado apuntando a su objetivo. Cada una tiene su tambor, su alcance, su recarga y su objetivo.
- **Recámaras**: cada una lleva una bala y hasta 2 pólvoras.
- **Mochila**: hasta 12 balas o pólvoras sueltas.
- **Editor de tambor**: se abre tocando el tambor del HUD o desde la pausa. Se toca una bala o pólvora y después otra recámara o la mochila. El botón *Auto-cargar* llena las recámaras vacías.
- **Balas nuevas**: madera, piedra rodante (bloquea el paso), muro de hielo (bloquea y enfría), bola de metal (rueda y rebota de enemigo en enemigo), delirio (aturde según el veneno), infecciosa (daño según el veneno) y aliento tóxico (nube de veneno).
- **Pólvoras**: 59 familias jugables, con el nombre, el icono, la descripción y los números del original:
  - área I–V, que además ralentiza la cadencia como en el original;
  - probabilidad y daño crítico, y crítico contra aturdidos;
  - número y distancia de los arcos eléctricos, y electricidad que prende;
  - las 6 de miedo, las 5 de veneno y las 4 de aceite;
  - fuego que se propaga;
  - congelación y frío más largos o más fuertes;
  - taladro de hielo y fuerza fragmentadora;
  - las de encanto;
  - búsqueda (de todo, enemigos, ardiendo, congelados, envenenados, en estasis o mojados);
  - estelas de fuego, escarcha, electricidad, aceite, veneno y agua;
  - velocidad, aceleración y desaceleración;
  - bumerán, ondas y deriva;
  - atravesar, transferencia cinética, inversión de fuerza y telequinesis (atrae gemas).
- **Reacciones del original**:
  - aceite + fuego: el doble de quemadura y salta a los aceitados de al lado;
  - agua + frío: congela al momento;
  - el agua apaga el fuego y el fuego descongela;
  - la electricidad corre por los mojados y prende a los aceitados;
  - lo congelado se rompe con fuerza o con 100 de daño, con daño de rotura y 3 esquirlas.
- Los **estados** se ven sobre cada enemigo: fuego, veneno, frío, aceite, agua y miedo.
- **Fuera por ahora**: las pólvoras de aliados, Caos e invocaciones (curación, orden, invocar suelo, estasis o vida de las invocaciones) y la bala teletransportadora. Llegan con el apuntado manual, el Caos y los aliados (0.11, 0.17 y 0.20).

## 0.5 en detalle: árboles de investigación (hecha)
- **Corrección del plan**: el cliente no tiene un árbol por bala. Tiene **11 árboles** (`SkillTreeData`) con **174 nodos** y **305 recetas**:
  - 133 «+» de balas;
  - 52 balas, 70 pólvoras, 10 pociones, 4 venenos y 36 construcciones.
- **Reglas del original** (código de `UnlockSkillTreeChildrenCmd`):
  - un nodo se abre al investigar la primera receta de su padre;
  - las recetas de un nodo de bala van en orden.
- **«+»**: cada bala del original trae hasta 5 proyectiles (`primarySpells`). El «+N» usa el proyectil N, con más daño o potencia.
- **Arcana** al terminar cada partida, gastada en la pantalla de **Investigación** del menú.
- **Carta *Investigación (+N)*** al subir de nivel.
- **Opciones → Partida → Bloqueos del original**: desactivado por defecto para no quitar nada de lo que había en la 0.4.
- Pociones, venenos y construcciones quedan investigados para la 0.6 y la 0.14.
- Materiales de las recetas: llegan con la Torre (0.14).

## 0.6 y 0.7 en detalle: objetos e interfaz original (hechas, salen juntas)
- **Pociones**: 18, con su curación, regeneración, velocidad y agua del cliente, en un cinturón de 4 huecos.
  - 10 se usan ya. Las de frío y calor, Caos y Torre llegan con su sistema (0.9, 0.17 y 0.14).
- **Encantamientos**: 43, en las 6 ranuras del original, según la máscara `validEquipmentTypes` del cliente.
  - 24 se usan ya. Resistencias e inmunidades llegan en la 0.8; esquiva en la 0.11; seguridad de mochila en la 0.14; curación de vida en la 0.20.
- **Cofres** de madera, hierro y piedra, con los sprites del original.
- **Armero**: el Joven Joshua, con sus diálogos originales, en los minutos 5, 15 y 25, con compra, venta y recompra.
- **Interfaz**: fuente Londrina Solid y 76 piezas del cliente:
  - corazón, figura encapuchada, reloj del Caos, barra de jefe, tambor, cinturón y viñeta;
  - ventanas con filigrana, botones naranjas y cajas del árbol de investigación.
- El editor de HUD gana el bloque *Pociones*.

## 1.0 en detalle: versión estable (hecha)
- `_test/campana10.gd` recorre la campaña entera: las regiones en orden, el jefe final de cada una, el Heraldo, el Oculus, el Dios exiliado, el final y su música, y la Torre.
- Música del final y de la Torre (`tools/audio_10_final.py`, `data/sonidos.json` → `musica_modo`, `musica_jefe_final`, `musica_torre`, `fanfarria_jefe`, `musica_final`).
- `arma.gd`: las armas flotantes apuntan al jefe más cercano a su alcance (`partida.jefe_cerca`, opción `armas_al_jefe`).
- Jefes de 20 a 90 s con el bot en casi todas las peleas (`docs/BALANCE.md`). Algún jefe de región o de evento llega a unos 130 s cuando el bot va flojo de nivel.

## 0.25 en detalle: revisión antes de la 1.0 (hecha)
- `docs/COMPARACION.md`: ids del original contra los datos del juego, por apartado (`tools/auditoria/comparar_025.py`).
- `docs/BALANCE.md`: matriz del bot (4 regiones × 5 dificultades, `_test/matriz.sh`) antes y después.
- `tools/revision_025.py`: entidades del original apuntadas, rape veloz y balance (balance.json → `dificultad`, `survivor`, `mundo`, `mapa`).
- `enemigo.gd`: rampa de dificultad y de daño de los primeros minutos. `partida.gd`: manadas que crecen. `mapa.gd`: translúcidos.
- El acumulado nuevo de capas pasa a la 2.0. Hoy pesaría 170 MB, más que el límite de GitHub, y el actualizador corta las descargas a los 60 s, lo que no se puede cambiar con una capa.

## 0.24 en detalle: Modo Sin Fin (hecha)
- Grupos de `chaos-entitytable-Challenge-New-01..05` (volcado del bundle `chaos_assets` con `tools/auditoria/volcar.py`, convertido con `tools/sinfin_24.py` a `data/sinfin.json`). El ácaro pequeño es el ácaro con menos vida y tamaño.
- `scripts/juego/sin_fin.gd`: oleadas, escalones, jefes (con `Jefes.aparecer_jefe`, sin sala ni victoria), récord y ranking en el progreso (`sinfin_record`, `sinfin_ranking`).
- Modo `sinfin` en `jefes.json` → `modos`: quita los jefes por minuto y apaga el reloj del Caos (la baba de los devoradores sigue).
- Ajuste: vida ×0,45 en la oleada 1 y +8 % por oleada, daño ×0,7 y +3 %; al principio el bot moría en la oleada 6.

## 0.23, 0.23.1 y 0.23.2 en detalle: contenido, mundo y audio restantes (hechas, una sola capa 0.23.2)
- **0.23**: balas reparación, electrochoque, vida, resurrección e invocar barro; 14 familias de pólvora más (74 jugables; quedan fuera base, random, wavy, removedamage y homing-friendly, que no hacen nada en un survivor); armas de jefe de Orión, Kolanna, Talia y Osiris; Wallace por fases; 41 armas raras por planos; estaciones de investigación de elemento y venenos (`tools/contenido_23.py`).
- **0.23.1**: procesado de la Torre (Horno, Horno de hechicero, compostador y evaporador, `scripts/core/procesado.gd`); abismos y puentes en `mapa.gd` (caer al vacío por empuje); esqueletos y bomba de baba con Spine; altar animado; emboscadas del original (`tools/mundo_231.py`).
- **0.23.2**: capas de la música (noche, combate y Caos) sincronizadas y fundidas en `sonido.gd`; ciclo de día y noche en `scripts/juego/dia_noche.gd` (`balance.json` → `noche`); sonidos de la Torre, del Caos y del mapa (`tools/audio_232.py`).
- Pruebas: `contenido23.gd`, `mundo231.gd` y `audio232.gd`.

## 0.20.1 en detalle: pulido de historia y jefes (hecha después de la 0.22.1; publicada como capa 0.22.2)
- `tools/npc_201.py` (después de `historia_20.py` y `jefes_19.py`):
  - marcos `dialogue-*-cuerpo.png` y `dialogue-*-cola.png`;
  - voces `assets/audio/vz_<voz>_<n>.ogg`, recortadas con ffmpeg de los bancos «NPCs» y «Bosses» (1,6 s);
  - `historia.json`: `voz`, `marco_cuerpo` y `marco_cola` por NPC, `voces`, `marco_margen` y `encargos`, con las conversaciones de encargo marcadas `encargo`;
  - `jefes.json`: `jynx`, `bill`, `snarl` y `constructo_archimaga`, y `propios` (región → minuto → jefe).
- `historia.gd`:
  - `encargo_de`, `avance`, `puede_entregar`, `entregar`, `bono` y `conversar`;
  - prioridad de la conversación: entrega, historia principal, encargo nuevo, lo demás, recordatorio, saludo.
- Enganches:
  - `torre_ui`, `npc_mapa`: usan `conversar`;
  - `objetos.precio`: descuento del Armero;
  - `torre.paso_escaneo`: cañón de mobiliario;
  - `jefes.preparar`: minijefes con `jefe_id` y jefes propios;
  - `partida.al_morir`: los minijefes cuentan como vencidos;
  - `dialogo.gd`: marco del original, rabito y voz;
  - opciones: `estilo_vineta` y `voces_npc`.
- `caos.json`: las grietas de emboscada salen desde los 240 s. `jefes.json`: minijefes en los minutos 7 y 17, con x6 de vida.

## 0.22 y 0.22.1 en detalle: libros y Grimorio (hechas, una sola capa)
- Sprites: `ext_nombres.py /tmp/libros22 "(?i)book|tome|lore|poster|wanted|letter|journal|scroll|parchment|page|codex|grimoire|encyclop|bestiar"`.
  - Lomos `book1..8`, atriles `bookof*` y `book-of-corruption`, estantes `*-bookshelf`, pergamino `journal-bg`, cartel `Wanted1` y dibujos `wanted_*`.
- `tools/libros_22.py` → `data/libros.json` y `assets/libros/`:
  - 49 libros: textos i2 `Book/*` limpios (`<b>`, `<i>` y `<color>` pasan a BBCode), sin relleno ni duplicados;
  - escuela, autor (`BookByline`), lomo, escuelas con su bono, escuelas por región, volumen por región, carteles y atriles.
- `tools/grimorio_22.py` (va después de `libros_22.py`, `historia_20.py` y `jefes_19.py`) → `data/grimorio.json`:
  - páginas con sus condiciones `escan:`, `escan_prefijo:`, `vencido:`, `vencido_alguno:`, `aliado:`, `edificio:` y `libro:`;
  - iconos en `assets/grimorio/`.
- Scripts:
  - `scripts/core/libros.gd`: estado `libros` en la Torre, encontrar, leer, escuelas, carteles y bonos;
  - `scripts/core/grimorio.gd`: progreso, tramos y bonos;
  - `Torre.bonos_partida()` suma los dos.
- `scripts/juego/libros_mapa.gd`: los atriles.
- `scripts/ui/lector.gd`: el lector.
- `torre_ui.gd`: estaciones `biblioteca` y `grimorio` (silueta con shader).
- Enganches: `partida.gd` (atriles), `objetos.gd` (flechas) y `jefes.gd` (carteles al vencer a un Jinete).

## 0.20 en detalle: NPC e historia I (hecha)
- Retratos: `ext_nombres.py /tmp/npc20 "(?i)barnaby|faunaby|darnaby|marnaby|gunsmith|bartender|voidskim|amber|granny|portrait|hilda|cryptomanc|bard|barbarian|npc"`.
  - Joven Joshua usa su icono de mapa; los Jinetes y el Dios, el primer cuadro de su idle.
  - Los marcos `dialogue-*` se copian para más adelante.
- `tools/historia_20.py` → `data/historia.json`:
  - 19 NPC (dónde viven, regiones, si se mudan a la Torre);
  - 122 conversaciones (436 líneas, agrupadas por clave i2, con tipo: historia, saludo, intro, encanto, vuelta o especial; etapa y si son de la historia principal);
  - 3 cinemáticas, 16 misiones (pasos con condición `stat:`, `visto:`, `jinete:`, `encantado:`, `vencido:`, `alma`, `edificio:`), Batel, encuentro y encanto;
  - además, `assets/historia/` y los iconos de flecha `assets/ui/map-icon-npc-*`.
- `scripts/core/historia.gd`: etapa, conversación siguiente, vecinos, NPC de la región, misiones, encanto, piezas, finales y cinemáticas (estado en la Torre: `historia`).
- `scripts/ui/dialogo.gd`: viñeta de cómic (la viñeta se recoloca al cambiar de tamaño, así crece hacia arriba).
- `scripts/juego/npc_mapa.gd`: el NPC de la partida.
- Enganches:
  - `partida.gd`: NPC, cinemática del Oculus, `encantar_jinete`, final bueno o malo y `_mostrar_fin`;
  - `balistica.gd`: encanto de los Jinetes;
  - `caos.gd`: piezas del Batel;
  - `jefes.gd`: diálogo previo de los Jinetes;
  - `objetos.gd`: flecha del NPC;
  - `torre_ui.gd`: Habitantes e Historia;
  - `opciones`: `npc_mapa`, `cinematicas` y `cinematicas_una_vez`.
- Incluye lo que era la 0.21 (16 misiones, cinemáticas, Jinetes encantables y finales).
- Pendiente: los marcos de viñeta del original como textura, más tareas por NPC (la chatarra de Hilda, el horno, los planos del Armero) y voces.

## 0.19 en detalle: jefes originales II (hecha)
- Render: `/tmp/j19/todo.sh` (con `/tmp/j18/render_jefe.sh`, ya arreglado: perdía la primera animación al juntar los metas) y `/tmp/j19/faltan.sh <esqueleto> <carpeta> <skin> alias=anim` para añadir animaciones a una carpeta ya hecha.
- `render.mjs`: cada cuadro va en su lienzo; si cairo lo deja en error, repite el último bueno.
- Los jefes enormes (Heraldo, Dios, manos) se renderizan ya a la escala a la que se ven (`/tmp/j19/grandes.sh`, variable `ESC`) y los sprites nuevos se importan con WebP con pérdida (`tools/importar_ligero.py`, tras importar): la capa pasaba de 100 MB (límite de GitHub).
- `tools/jefes_19.py` amplía `data/jefes.json` (va después de `tools/jefes_18.py`; con un argumento que no existe no copia sprites):
  - Talia, `manowar` (el Heraldo despierto: sprite y escala por nivel), `heraldo` (modo invocar), `dios` (modo Oculus, con manos);
  - jefes de evento, `eventos`, `manos`, `jinetes`, `modos`, `alma` y la prueba de Talia;
  - iconos: alma fracturada y portal del Oculus (`assets/caos/`).
- `scripts/juego/jefes.gd`:
  - ataques nuevos: tajo, francotiro, teleporte, rayo, elementos, manos, erupción y entrada (cada parámetro puede usar otro ataque como base con `como`);
  - `modo_activo`, `modo_abierto`, `vencidos`, `aparecer_jefe`, `aparecer_heraldo`, `paso_mano`, `al_morir` y `lineas`.
- `caos.gd`: Heraldo con `Jefes.aparecer_heraldo`, grietas de evento (`_eventos`, `eclosionar`) y nivel inicial del modo Oculus.
- `menu.gd`: botón «El Caos» con los tres modos y los Jinetes vencidos; el jefe final de cada región sale de `Jefes.nombre_final`.
- Progreso: `jefes_vencidos`, `alma` y `modo_caos`.
- Pendientes que siguen: Snarl, Bill y Jynx como minijefes propios, y las cinemáticas y finales (0.20).

## 0.18 en detalle: jefes originales I (hecha)
- Render: `/tmp/j18/render_jefe.sh` llama a `render.mjs` animación por animación (para no quedarse sin memoria) y junta los metas. Skins: Isa por defecto, Orión «base».
- `tools/jefes_18.py` → `assets/sprites/{mechantress,orion,kolanna}` y `data/jefes.json`:
  - vida, fases con su lista de ataques y parámetros;
  - arma de recompensa, minijefes por región (minutos 5 y 17, vida ×8), sala y pruebas de caza.
- `scripts/juego/jefes.gd`:
  - `preparar()` cambia el jefe final de la región y añade los minijefes;
  - la IA `jefe_original` hace fases e invulnerabilidad, y los ataques escopeta, disparo, ametralla, embestida, salto, granadas, mortero, hielo, giro, invocar y torretas;
  - también lleva la sala (`abrir_sala`, `paso_sala`, `dibujar_sala`).
- Enganches:
  - `enemigo.gd`: `invulnerable_t` y la IA;
  - `partida.gd`: preparar, sala y prueba del minijefe;
  - `recompensas.gd`: pruebas isa/orion/kolanna y su canje con arma;
  - `torre_ui.gd`: la Mecana.
- Pendiente para la 0.19: Snarl, Bill, Jynx, el resto de constructos y las animaciones que faltan en los Spine (tentáculos de Orión, salto de Kolanna).

## 0.17 en detalle: el Caos (hecha)
- `tools/caos_17.py` → `data/caos.json` (tiempos, textos del original, grieta de emboscada y Heraldo), los sprites (`ambush-rift` y `chaos-has-awoken` renderizados con `render.mjs`; reloj de arena del cliente) y los sifones activados en `objetos.json`.
- `scripts/juego/caos.gd`: reloj, niveles, despertar, Heraldo, retroceso, fin del mundo, grietas y baba.
- Ganchos en `partida.gd`, `eventos_mapa.gd`, `jugador.gd` (sifones), `auto.gd`, `guardado.gd`, `hud.gd`/`hud_piezas.gd` (`RelojCaos`, `caos_despierta`) y `fin.gd`.
- Balance con el bot (que no cierra grietas) en ★: llega al minuto 28-31 y a veces cae en el despertar.
- `_test/caos.gd` en `todas.sh`.

## 0.16 en detalle: recompensas y desafíos (hecha)
- `tools/recompensas_16.py` → `data/recompensas.json` (pruebas, frases de la Mecana sacadas de i2, desafíos, objetivos y misiones) y `assets/recompensas/` (iconos `ui-bounty-*` y `map-icon-bounty` del cliente, sacados con `/home/claude/wagtools/ext_nombres.py`).
- `scripts/core/recompensas.gd`: pruebas, canje, desafíos (`aplicar_inicio`, `al_aparecer`), contratos y misiones (`fin_partida`).
- Ganchos en `partida.gd`, `eventos_mapa.gd`, `jugador.gd` (sin pociones, sin curación), `objetos.gd` (sin Armero), `guardado.gd`, `fin.gd`, `menu.gd` (desafíos y misiones) y `torre_ui.gd` (Tablón y Mecana).
- `_test/recompensas.gd` en `todas.sh`.

## 0.14 y 0.15 en detalle: la Torre (hechas)
- `/home/claude/wagtools/torre_ext.py` saca del cliente los sprites de estaciones, muebles, recursos, escáner y suelo; `tools/torre_14.py` escribe `data/torre.json` y `assets/torre/`.
- `scripts/core/torre.gd`: recursos, lo conocido, estaciones, inicio de partida (`aplicar_inicio`), botín, escáner, baúl y venta, estadísticas, salas, decoración, tienda y logros. Todo en `progreso.torre`.
- `scripts/ui/torre_ui.gd`: la pantalla de la Torre con sus ventanas.
- Ganchos en `partida.gd` (botín, escáner, bonos, fin), `jugador.gd` (`torre_bono`, `_resucitar`), `mapa.gd` (objetos escaneables), `eventos_mapa.gd`, `fin.gd`, `menu.gd` e `investigacion.gd` (Laboratorio).
- `_test/torre.gd` en `todas.sh`.

## 0.13 en detalle: guardado (hecha)
- `scripts/core/guardado.gd`: ranuras (`user://ranura_N.json`, la activa en `progreso.json`), respaldos (`user://respaldos/`), WAG2 y partida a medias (`user://partida_N.json`: `foto`, `preparar_continuar`, `aplicar_mapa`, `aplicar`).
- `partida.gd`: guardado cada `balance.guardado.cada_seg`, al pausar o cerrar la app y con «Guardar y salir»; se borra al terminar.
- `menu.gd`: «Continuar». `opciones_ui.gd`: pestaña Guardado nueva.
- `_test/guardado.gd` en `todas.sh`.

## 0.12 en detalle: automatización (hecha)
- `scripts/juego/auto.gd`: puntuación de mejoras por tipo y estilo, y elección de poción según la situación.
- `mejora.gd`: marca la elegida y la aplica tras `balance.auto.espera_mejora` (0,9 s) si no tocas otra.
- `hud.gd`: bloque *Botón AUTO* y panel. Opciones `auto_mejoras`, `auto_estilo`, `auto_pociones`, `auto_umbral` y `boton_auto`.
- `_test/auto.gd` en `todas.sh`.

## 0.11 en detalle: controles avanzados (hecha)
- `jugador.gd`: esquiva con cargas (`esquivar`, `_paso_esquiva`, estela), carrera, `apuntado`, `cambiar_arma` y `vibrar`. Parámetros en `balance.json` → `jugador.esquiva_*` y `carrera`.
- `arma.gd`: con apuntado manual dispara hacia donde apuntas sin necesidad de objetivo; `solo_recargar` mientras corres.
- `hud.gd` / `hud_piezas.gd`: bloques *Esquiva* (cargas `dodge-container`/`dodge-bar` del original) y *Cambio de arma*; segundo joystick táctil en la mitad derecha.
- `scripts/core/mando.gd`: acciones de mando y teclado creadas al arrancar (sin tocar `project.godot`) y foco para los menús.
- Bala teletransportadora (`balistica.gd` → `partida.teletransportar`), encantamientos de esquiva activados, sonidos de `tools/audio_11.py`.
- `_test/controles.gd` en `todas.sh`.

## 0.10.3 en detalle: reto, progresión e icono (hecha)
- `enemigo.gd`: aguante de los jefes (`_iniciar_aguante`, `_aguantar`), parámetros en `balance.json` → `jefes`.
- `balance.json` → `survivor` (vida 0.36, daño 0.45, vida por minuto 0.10) y `economia` (oro y corazones), medidos con `_test/simulador.gd -- 3 31 dif=1`.
- `scripts/core/progresion.gd`: regiones y dificultades por orden, con migración de guardados viejos y modo libre. Va aparte de `datos.gd` para que la versión sea una capa pequeña.
- Menú: logo (`assets/ui/logo/`) y ventana de región con selección y «¡A jugar!». Icono de la app y adaptativo en `export_presets.cfg` (APK nueva).
- `_test/progresion.gd` en `todas.sh`.

## 0.10.2 en detalle: efectos del original y visibilidad (hecha)
- `tools/vfx/exportar_vfx.py` saca los 174 prefabs de efectos del cliente (módulos del ParticleSystem, material y textura).
- `tools/vfx/simular_vfx.py` los simula (forma, emisión, color, tamaño, velocidad, UV, ráfagas, mezcla aditiva) y los pre-renderiza a hojas de 20 fps con la cámara a 40° del juego.
- `tools/vfx/assets_vfx.py` copia las familias usadas a `assets/efectos/` (173 efectos, 14 MB) y escribe `data/efectos.json` (familia → niveles).
- `scripts/juego/efectos.gd`: disparo, impacto y proyectil como sprites animados, con capa aditiva y tope por calidad (70/35/14/0).
- Opciones → Mod Plus: estilo Original/Remaster y calidad de partículas.
- `_test/efectos.gd` y `_test/visibilidad.gd` en `todas.sh`. La auditoría encontró 4 animaciones que se volvían invisibles (recortadas con `tools/spine/recortar_vacios.py`) y las recompensas sin marca visible (cartel de la región).

## 0.10.1 en detalle: actualizador por capas (hecha)
- `scripts/core/capas.gd`, traído de MagicCraft Survivors 2.1.13:
  - `Datos._init` carga las capas instaladas, en orden, antes que el resto del juego;
  - la búsqueda planea solo las capas que faltan (o la base si cambió) y comprueba el SHA-256 de cada una;
  - si una capa no arranca dos veces seguidas, se quita sola;
  - las capas sin código se aplican sin reiniciar.
- `tools/hacer_capa.py` y `tools/pck.py` cortan del parche exportado solo los archivos cambiados desde el commit de la versión anterior.
- **Sin APK nueva**: el cargador va dentro del parche. La APK 0.1 (y cualquier juego en la 0.10 o antes) baja la 0.10.1 como un parche normal; desde ahí, capas.
- Prueba de punta a punta `_test/capas.sh`: base, capa de datos de 5 KB y capa de código de 4 KB.
  - Solo baja 9,8 KB.
  - Al reiniciar carga las dos.
  - La de datos se aplica en caliente.
  - Un juego viejo ve la base.

## 0.10 en detalle: audio original, HUD por piezas y menús para el móvil (hecha)
- **Audio de los 19 bancos FMOD**:
  - música de cada región (de 3 a 4 temas que se alternan), de los jefes de cada región, del título y del golpe al fragmento;
  - ambiente de cada región y del Caos;
  - disparo por tipo de arma y elemento, y recarga por arma;
  - voz de alerta, ataque y muerte de cada enemigo; sonidos de eventos.
- **HUD por piezas** (de MagicCraft 2.1.2): el cronómetro va dentro de la ventana del reloj. Vida, nivel, vida en texto, reloj, cronómetro, bajas y oro se mueven por separado, con ajuste fino, centrar, imán y «pegar al grupo».
- **Menús para el móvil** (de MagicCraft 2.1.4, 2.1.6 y 2.1.9): listas que se arrastran con el dedo, prueba de todas las pantallas en 3 resoluciones y pestaña Mod Plus.
- **Pendiente**:
  - partículas originales (0.10.1);
  - la capa nocturna de la música y sus capas de combate y del Caos (el original las mezcla por parámetros de FMOD).

## 0.9 en detalle: mapas originales (hecha)
- **Mapa generado como el worldgen del cliente**: los biomas de cada región por anillos de tier y celdas de Voronoi.
  - El suelo de cada bioma sale de Perlin, con sus umbrales y sus tiles.
  - Las estructuras están hechas a mano: ruinas, cementerios, granjas, arrecifes, barcos...
- **Bordes entintados entre terrenos** con las formas `ground-shape-*` del original; texturas de suelo del cliente.
- **207 objetos del mundo** (rocas, árboles, ruinas, cofres, depósitos...). Son mallas 3D del cliente pre-renderizadas con su cámara (40°).
  - Los sólidos bloquean al jugador y a los enemigos.
  - El agua profunda va a ×0,4 de velocidad y los caminos a ×1,2.
- **Eventos**: cartel de recompensa, campamento del culto con fragmento de mundo, falla del Caos, altar de mapa, emboscada, depósitos de recursos y cofres del mapa.
- **Minimapa** con colores del original, iconos de mapa del cliente y la flecha al jefe; **dificultad ★ a ★★★★★**.
- **Pendiente**:
  - abismos y puentes (`region-chasm`);
  - libros de saber;
  - objetos con Spine (plantas recolectables, esqueletos, copa de las magnolias);
  - la música de cada región (0.10).

## 0.8 en detalle: enemigos de todas las regiones (hecha)
- **Región a elegir** al jugar: Imperium ★, El Páramo ★★, Los Yermos gélidos ★★★ y El mar Árido ★★★★, cada una con su suelo original.
- Los **63 enemigos de la wiki** pre-renderizados desde su Spine, con la vida del cliente:
  - incluye los 4 cultos pistoleros, uno por región;
  - y 5 del Caos desde el minuto 12.
- IA nueva: salto, aliento, francotirador, escondidos, ladrón, kamikaze, rayo, invocadores y manadas.
- Ataques con elemento y estados en el jugador. Las resistencias e inmunidades del equipo ya funcionan.
- Los 18 modificadores de élite del original.
- **Pendiente para la 0.9**: decorados, biomas y eventos de cada región.
- **Pendiente para la 0.17**: Acólito, Heraldo y grietas del Caos.

## Sistemas del original y dónde entran
| Sistema original | Cómo entra en el survivor | Versión |
|---|---|---|
| Armas con tambor, cadencia y recarga | El arma dispara sola las balas cargadas en orden | 0.1 / 0.3 |
| Balas (64) y sus niveles | Se consiguen al subir de nivel, en cofres y en la tienda | 0.1 / 0.4 |
| Pólvoras (89) | Modificadores que se aplican a las balas | 0.4 |
| Elementos, estados y reacciones | Igual que en el original | 0.4 |
| Árboles de investigación (11 árboles, 305 recetas) | Arcana entre partidas, «+» de las balas y carta en la partida | 0.5 |
| Encantamientos (43) | Equipo en 6 ranuras + mejoras pasivas | 0.6 |
| Pociones (18) | Cinturón de pociones en el HUD | 0.6 |
| Armero y comercio | Tienda del Joven Joshua dentro de la partida | 0.6 |
| HUD y menús originales | Corazón, reloj del Caos, barra de jefe, ventanas y fuente | 0.7 |
| Regiones y biomas | Un mapa de 30 min por región | 0.9 |
| Recompensas, fallas del Caos y fragmentos de mundo | Eventos dentro del mapa | 0.9 / 0.16 / 0.17 |
| La Torre (base, fabricación, escaneo, construcción) | Campamento entre partidas y progresión | 0.14 / 0.15 |
| Reloj y niveles del Caos | Tiempo de la partida y dificultad | 0.17 |
| Jefes (6 + Caos verdadero) | Jefes de los minutos 10, 20 y 30 y final | 0.8 / 0.18 / 0.19 |
| NPC, misiones y diálogos | Historia y cinemáticas | 0.20 / 0.21 |
| Libros y wiki | Libros y Grimorio | 0.22 / 0.22.1 |
| Oleadas del Caos | Modo Sin Fin | 0.24 |
| Exploración por regiones | Modo clásico | 1.1 |
| DLC, colaboraciones y *glamours* | Contenido extra | 1.2 |

## Tomado de MagicCraft Survivors (y de Ragnarok y Animon)
| Función | Versión |
|---|---|
| Actualizador con parches, huella nativa y vuelta atrás (optimizado) | **0.1** |
| Pruebas automáticas (`_test/todas.sh`) y bot de balance que mide jefes | 0.1 |
| Pooling, grid espacial y tope de proyectiles | 0.2 |
| Opciones con pestañas y editor de HUD con perfiles | 0.2 |
| Editor por ranuras (varitas → tambor) con auto-armar | 0.3 |
| Debilitamiento de jefes si la pelea se alarga | 0.8 / 0.10.3 |
| Minimapa, flecha guía y dificultad ★ → ★★★★★ | 0.9 |
| Logros, desbloqueos y enciclopedia con porcentaje | 0.15 / 0.22 |
| Guardado con ranuras, respaldo y exportar/importar | 0.13 |
| Apuntado manual con segundo joystick y mando Bluetooth | 0.11 |
| Cinemáticas con botón Saltar y opción solo la primera vez | 0.21 |
| Modo Sin Fin con ranking local | 0.24 |
| Mundo completo en orden, modo clásico y contenido extra | 1.0 / 1.1 / 1.2 |
| Port a PC con teclado, ratón y cursor del original | 2.1 |
