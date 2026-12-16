# Cambios

## 0.2 — Arquitectura para miles de proyectiles + editor de HUD + Opciones completas
**Llega como parche** desde **Opciones → Actualizador** sobre la APK 0.1. La [APK](https://github.com/moportor6-art/WizardsAndGuns-Survivor/tree/builds/apk) sigue siendo la misma.

### Funcionalidades
- **Rendimiento**:
  - enemigos y balas reciclados (*pool*) y listas compactadas una vez por cuadro;
  - choques de balas por la rejilla sin crear listas, con clave entera de celda y la mitad de comprobaciones por cuadro (no atraviesan a nadie a 60 FPS);
  - sprites que solo se actualizan al cambiar de cuadro.
  - **Prueba de estrés** (220 enemigos, ~620 balas, tambor de 6 balas de nivel V): de 3,06 a **2,24 ms por cuadro**, un 27 % menos.
- **Separación de enemigos**: ya no se apilan en un mismo punto.
- **Tope de seguridad de balas** en Opciones (200 a 2.000) y **calidad de efectos** alta o baja.
- **Editor de HUD**, desde la pausa:
  - mueve y escala cada bloque (vida y nivel, tiempo, bajas y oro, pausa, tambor, barra de jefe);
  - preajustes Compacto, Grande, Zurdo y Mínimo;
  - joystick en toda la pantalla, en la izquierda o en la derecha;
  - un perfil para horizontal y otro para vertical.
- **Vertical** a buen tamaño: la base de la interfaz cambia sola a 720x1280.
- **Opciones completas**:
  - Gráficos: FPS, calidad, tope de balas, números de daño, animación de muerte, decorado, mostrar FPS y vibración;
  - Sonido;
  - **Guardado**: copiar o importar el progreso con un texto `WAG1:` y borrar con confirmación;
  - Actualizador.
- La **pausa** muestra el tambor y los encantamientos que llevas, y tiene el botón **Editar HUD**.
- **Gunmancer**: animaciones originales de **disparar** (retroceso de la pistola, cuando estás quieto) y de **recibir daño**.
- **Bala venenosa**: deja su **charco de veneno**, que suma pilas a quien lo pisa.
- **Balance**: la Madre de los aojatos tiene x3 de vida y Bill x1,6, ajustados con el simulador.

### Pruebas
- `_test/todas.sh`: compilación, datos, actualizador, **estrés** (falla si el cuadro medio pasa de 6 ms), bot de 36 minutos inmortal (gana) y bot de 8 minutos.
- **Simulador de balance**, 3 partidas de 36 minutos: 3 victorias, nivel medio 91. Duración media de los jefes:
  - Madre de los aojatos: 42 s;
  - Bill: 85 s;
  - La Mecantadora: 98 s.
- Capturas de la partida en vertical, del editor de HUD y de las Opciones.

### Pendiente o simplificado
- El tope es global; el tope por arma llega cuando haya varias armas (0.3).
- Las medidas de rendimiento son de CPU en el servidor, no en un móvil real.
- El editor de HUD solo se abre durante la partida (desde la pausa).

### Compatibilidad
- Parche sobre la APK 0.1: no cambia el motor, `project.godot` ni el actualizador.


## 0.1 — Prototipo jugable grande + actualizador desde el primer día
**Descarga**: APK en la rama [`builds`](https://github.com/moportor6-art/WizardsAndGuns-Survivor/tree/builds/apk). Desde aquí, las versiones siguientes llegan como parche desde **Opciones → Actualizador**.

### Funcionalidades
- Partida survivor de **30 minutos en el Imperium** (la primera región del original):
  - suelo y decorado originales (adoquines, estatuas, pilares y escombros);
  - música original *The Way of the Gear*.
- **El Gunmancer** del original (Spine 4.1 pre-renderizado):
  - quieto y correr, de frente y de espaldas;
  - muerte.
- **La pistola con tambor**:
  - dispara sola al enemigo más cercano dentro de su alcance;
  - cada pulso suelta a la vez las balas de todas las recámaras cargadas, en abanico;
  - el tambor se vacía y **recarga** con los tiempos del original;
  - las 5 pistolas del original (de *Pistola de chispa cochambrosa* a nivel V) con su tambor, tiempo entre tiros, recarga y alcance reales.
- **48 balas reales de 16 familias**, con nombre, descripción e icono originales:
  - con niveles I a V: destrucción, fuego, frío, fuerza, veneno, chispa, relámpago y encanto;
  - únicas: congeladora, estasis, aterradora, aturdidora, aceitosa, de agua, tranquilizadora y de espinas;
  - el daño sale de las curvas `NumberTable` del original (por ejemplo, *Bala ardiente I* hace 30 y *Bala de destrucción V*, 166).
- **Efectos de estado**:
  - quemadura (el doble con aceite), frío que ralentiza y congela;
  - pilas de veneno con su remate;
  - chispas que saltan entre enemigos (el doble de daño si están mojados) y relámpago en área;
  - empuje de fuerza, estasis, miedo, aturdimiento y calma;
  - **encanto**: el enemigo lucha a tu lado;
  - espinas que hieren en el suelo.
- **Los 9 enemigos del Imperium**, con la vida y el daño de sus ataques sacados del cliente:
  - pequeña mecana, aojato, mecaguardián endeble, cría de cabricornio, mecana torreta, saqueador, mecaguardián, cabricornio y mecana constructora;
  - comportamientos: cuerpo a cuerpo, tiradores que guardan distancia, torretas, lanzadores de bombas con aviso en el suelo, embestidas y golpe en área.
- **Élites y jefes**, con su barra y aviso:
  - minuto 10: Madre de todos los aojatos, que embiste e invoca aojatos;
  - minuto 15 (élite): el saqueador jefe de banda;
  - minuto 20: Bill, con combos de embestida, rocas y crías;
  - minuto 25 (élite): la Mecana de la archimaga;
  - minuto 30: **La Mecantadora**, con su escopeta Wallace, embestida, mecanas y torretas, y 3 fases. Si la vences, ganas.
- **EXP, oro y subida de nivel**: eliges 1 de 3 entre:
  - bala nueva o mejora de bala;
  - recámara extra (hasta 6);
  - pistola mejor;
  - uno de los 10 encantamientos del original (salud, regeneración, cadencia, recarga, movimiento y daño de fuego, frío, eléctrico, veneno y fuerza).
- Corazones de vida que caen a veces y siempre de los jefes.
- **HUD táctil**:
  - vida, EXP, nivel, tiempo, bajas y oro;
  - el **tambor** con el icono de cada bala cargada, la siguiente resaltada y el anillo de recarga;
  - barra de jefe, números de daño, aviso rojo con poca vida;
  - joystick libre en toda la pantalla y pausa (también al salir de la app).
- Pantalla de victoria o derrota con estadísticas; récords en el menú.
- **Actualizador por parches** (el mismo de MagicCraft Survivors):
  - busca solo al abrir el juego;
  - pestaña en Opciones con descarga, progreso, reinicio y volver a la versión de la APK;
  - verifica el SHA-256 y vuelve atrás solo si un parche no arranca.
- **Opciones**:
  - Gráficos: FPS sin tope o limitados, números de daño, mostrar FPS, vibración;
  - Sonido: música y efectos;
  - Actualizador.
- Sonidos originales de disparos por elemento, recarga, rayo, impactos, muertes, gritos de enemigos, escopeta de la Mecantadora, interfaz y curación.

### Sistemas reutilizados de MagicCraft Survivors
- Actualizador por parches y `tools/hacer_parche.py` (con el repo y la APK base 0.1).
- Gestor de sonido con tope de voces, opciones guardadas y ventana de Opciones con la pestaña del actualizador.
- Pre-render de Spine (`tools/spine/render.mjs`), adaptado a Spine 4.1 binario y con supermuestreo 2x sin costuras.
- Joystick flotante, rejilla espacial de colisiones y dibujo por lotes de balas.

### Herramientas nuevas
- `tools/auditoria/`:
  - volcado de *typetrees* de los bundles con el código del juego (UnityPy + TypeTreeGenerator);
  - lector de `I2Languages`;
  - extracción de Spine, texturas, iconos y bancos FMOD;
  - evaluador de curvas `NumberTable`.
- `tools/datos_01.py`: genera `data/balas.json`, `armas.json`, `enemigos.json`, `mejoras.json` y los textos.
- `tools/assets_01.py` y `tools/audio_01.py`.
- `tools/spine/lote.sh`.

### Pruebas (`_test/todas.sh`)
- Compilación de todos los scripts.
- Datos: 48 balas con icono y texto, 5 pistolas, sprites de enemigos y jefes, tarjetas de mejora.
- Actualizador: versiones, decisión con distintos manifiestos y rechazo de un archivo dañado.
- **Bot**: partida completa de 36 minutos (gana a La Mecantadora) y partida normal de 8 minutos.
- Bot sin ser inmortal, con la vida final de los jefes (x3; La Mecantadora x1,65):
  - una partida perdida en el minuto 10, contra la Madre de los aojatos;
  - una ganada: la Madre de los aojatos duró 41 s, Bill 165 s y La Mecantadora 113 s.
  - El bot no apunta ni elige bien sus mejoras; una persona lo hará mejor.

### Simplificaciones (honestas) y pendientes
- **Región**: es el Imperium y no Frozen Wastes, porque es la primera región del original. Frozen Wastes llega con el resto de mapas (0.8–0.9).
- **Gunmancer**:
  - lleva la ropa por defecto del esqueleto;
  - el muñeco de 1.699 piezas y los *glamours* llegan en la 1.2;
  - aún no tiene animaciones de disparar ni de recibir daño.
- **IA de enemigos**: es del port (perseguir, distancia, embestida, área). Las líneas de tiempo de ataque del original llegan en la 0.8; los jefes completos, en la 0.15.
- **Ajustes de survivor** (en `data/balance.json`):
  - vida de enemigos x0,25 y de jefes x3 (La Mecantadora x1,65);
  - daño enemigo x0,32 y balas enemigas x0,6;
  - pulso de la pistola x0,6;
  - las balas lentas del original solo se frenan al 15 %.
- **Sin pólvoras** ni reacciones entre elementos completas: llegan en la 0.4. El veneno aún no deja charcos.
- **Efectos de partículas**: las balas se dibujan como brillos del color de su elemento. Las partículas originales llegan en la 0.10.
- **Música**: no se puede saber qué pista FMOD es la de cada región, así que es una elección provisional (*The Way of the Gear* en el Imperium, *Take Your Shot* en los jefes).
- Ya funcionan las pantallas horizontal y vertical. El editor de HUD llega en la 0.2.
- **No probado en un teléfono real** en esta sesión. Las pruebas son *headless* y con capturas en un escritorio virtual.

### Compatibilidad
- Android 64 bits (arm64-v8a), Godot 4.3, renderizador de compatibilidad.
- APK base de los parches: **0.1**.


## 0.0 — Auditoría del cliente
- Cliente: *Wizard with a Gun* para PC, Unity 2020.3.48f1 en Mono.
- Código leído con ILSpy: `WizGun.dll` (4.140 archivos) y el motor propio de Galvanic (ECS, IA y generación de mundo).
- Datos en Addressables (22 bundles):
  - 64 balas, 30 armas, 89 pólvoras y 354 nodos de árbol de habilidad;
  - 43 encantamientos, 18 pociones, 274 *glamours* y 220 construcciones;
  - 63 enemigos, 9 del Caos, 6 jefes y 14 aliados;
  - 141 diálogos, 16 misiones y 58 libros.
- Arte:
  - 64 esqueletos Spine 4.1, que se pre-renderizarán a hojas de sprites;
  - 1.699 piezas del muñeco del mago.
- Audio: 19 bancos FMOD (982 MB), que se convertirán a `.ogg` para Android.
- Textos: localización I2 con español.
- Roadmap por versiones con el mismo formato que MagicCraft Survivors, con el actualizador desde la 0.1.
- Herramientas de auditoría en `tools/auditoria/`.
