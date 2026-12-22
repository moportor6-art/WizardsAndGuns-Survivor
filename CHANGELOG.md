# Cambios

## 1.0.12 — Crossover con MagicCraft: la Reaper (capa 1.0.12)
**Llega como capa 1.0.12** desde **Opciones → Actualizador**. Hay que reiniciar.

**La Reaper**, del *Conjunto de Reaper* de MagicCraft Survivors (allí es un crossover de *Backpack Battles*), jugable con todo lo suyo:
- **Desbloqueo, difícil**: vence al **Dios exiliado** al final del Oculus en **★★★★ o más**. Se elige en la ventana de la región, con el botón nuevo **Personaje**.
- **Sus sprites** de MagicCraft: quieta y andando, de frente y de espaldas, y su muerte de 24 cuadros. Están a la talla del Gunmancer.
- **Su varita, la Guadaña de muerte**, como arma propia de 5 niveles: tambor corto (7–11), recarga rápida y balas grandes y lentas.
- **Su tambor inicial**, que imita la varita: Serpiente espectral y Cristal de veneno. Son balas de veneno con *Traspasaenemigos* y *Serpenteo*.
- **La Segadora**, su reliquia de personaje: el daño de **veneno y quemadura ×2**.
- Vida −10 %.
- **Lo demás**:
  - en la Armería entrena su Guadaña como una familia más (aparece cuando la tienes);
  - las mejoras globales del Gunmancer le valen igual;
  - la Mesa de carga no le cambia el arma ni la bala.
- **Su arma es solo suya**: al Gunmancer no le sale la Guadaña en las mejoras ni en los premios.
- Herramientas `tools/cruce_reaper.py` (sprites e iconos desde el repo de MagicCraft) y `tools/cruce_1012.py` (datos). Datos en `data/cruce.json`. Nueva prueba `_test/cruce1012.gd`. La captura admite `pj=reaper`.

## 1.0.11 — +50 % de dificultad y más fluidez (capa 1.0.11)
**Llega como capa 1.0.11** desde **Opciones → Actualizador**. Hay que reiniciar.

**Dificultad +50 % en general** (todas las regiones, las 5 dificultades y todos los modos: historia, Heraldo, Oculus y Sin Fin):
- Vida de los enemigos ×1,5 (0,36 → 0,54).
- Vida de los jefes ×1,5 (2,6 → 3,9).
- Daño de los enemigos ×1,5 (0,45 → 0,675). Sus balas y ataques de área también suben, porque salen de ese daño.
- Se ajusta en `data/balance.json` → `survivor`.

**Fluidez** (la caída a unos 45 FPS con muchos enemigos):
- **Suelo**: el shader hacía 24 senos y 9 lecturas por píxel en toda la pantalla.
  - Ahora el ruido de los bordes ondulados es una sola lectura de textura, con la misma forma.
  - Los bordes entre terrenos solo se buscan en los tiles que los tienen, la mayoría ya no.
  - Es lo que más pesaba en pantallas de alta resolución.
- **Gemas, balas y charcos**: se dibujan con texturas pequeñas, así el motor los junta en una sola llamada. Antes cada círculo o rombo era una llamada aparte, con decenas de triángulos.
  - Llamadas de dibujo en una partida de 15 min: de unas 930 a unas 615.
  - Triángulos: de 26 000 a 11 000.
- **HUD**: los textos y barras se redibujan 20 veces por segundo y el minimapa 15, en lugar de en cada cuadro. Rehacer el HUD entero costaba unos 3 ms por cuadro. El tambor, la esquiva y el arma siguen en cada cuadro por sus animaciones.
- **Gemas en el suelo**: con más de 250, la gema nueva se suma a otra igual a menos de 220 px. Antes probaba solo una al azar y llegaba a haber 800 gemas.
- **Enemigos y obstáculos**: cada enemigo se aparta de rocas y árboles un cuadro de cada dos, y solo cerca de la pantalla.
- **Medidas** (partida de 15 min, 220 enemigos): el cuadro pasa de unos 11 ms a unos 7,7 ms de CPU, sin contar el dibujo en la GPU, que también baja. La prueba de estrés da 4,4 ms.
- Nueva medida `_test/fps.gd`: cuadros reales con dibujo, llamadas de dibujo y tiempo de los scripts.

## 1.0.10 — Esencia del Caos: niveles abisales, pasivas del Caos y aura (capa 1.0.10)
**Llega como capa 1.0.10** desde **Opciones → Actualizador**. Hay que reiniciar.

- **Esencia del Caos ✦**: los **jefes finales** de región dan 10 siempre; en lo difícil (★★★★ o más, un modo de Caos como el Oculus o el sin fin, o el Caos en nivel 3+) cualquier jefe da 3 y ganar suma 10 por estrella por encima de ★★★ (mínimo 10). Sale en el resumen de la partida.
- **Niveles abisales**: en la Armería, cuando una estadística (de un arma o del Gunmancer) llega a su tope, el botón **Abisal** la sube **2 niveles más** con esencia (6 ✦ y 12 ✦; los caros, más). Las balas extra no tienen niveles abisales.
- **Pasivas del Caos** (una vez, valen en todas las partidas):
  - **Tambor sobrecargado** (30 ✦): con el tambor lleno, la primera tanda de cada arma hace **+15 %** de daño.
  - **Segundo aliento** (40 ✦): una vez por partida, al caer **revives con el 30 %** de la vida (después del Altar de resurrección si lo tienes).
  - **Eco del Caos** (35 ✦): cada **10 bajas**, la siguiente recarga es **instantánea**.
- **Aura del Caos**: con las tres, un anillo rosa que late a los pies del Gunmancer, con chispas que suben.

## 1.0.9 — Armería ampliada, el Gunmancer y más pasivas del Armero (capa 1.0.9)
**Llega como capa 1.0.9** desde **Opciones → Actualizador**. Hay que reiniciar.

**Armería** (Torre, con arcana): ahora primero eliges qué entrenar y luego ves solo sus estadísticas.
- **Por familia de arma**, además de tambor, recarga, cadencia, alcance y precisión: **daño** +5 %, **probabilidad de crítico** +3 % y **daño crítico** +10 % (los críticos cuestan el doble), **velocidad de bala** +6 %, **empuje** +10 %, **daño elemental** +6 % (fuego, frío, rayo y veneno) y **balas extra por tiro** (+1; tope 2 y seis veces más cara).
- Nueva carencia de **daño** para las armas de poco daño (varitralladora, trabuco, Esquirol…).
- **Gunmancer** (vale en todas las partidas): vida máxima +5 %, regeneración +2 PS/s, armadura −3 % de daño recibido, esquiva +2 % (cara), recarga del dash −6 %, velocidad +4 %, robo de vida +3 % (cura un 2 % de la vida al matar; cara), imán +12 %, experiencia +5 % y **oro +10 %** por nivel.

**Armero** (en la partida, con oro): además de las 2 pasivas de siempre, vende 2 de estas: Piel de cuero (armadura), Paso etéreo (esquiva), Sed de sangre (robo de vida), Imán, Sabiduría (experiencia) y **Bolsa de la suerte** (+20 % de oro). Suben de precio con cada compra y se guardan con la partida. La tienda sola también las compra.

## 1.0.8 — Armas flotantes con profundidad y sombra (capa 1.0.8)
**Llega como capa 1.0.8** desde **Opciones → Actualizador**. Hay que reiniciar.

- **Profundidad**: el arma que va por la parte de atrás del giro se dibuja **detrás del Gunmancer**, un poco más chica y apagada; la de delante, encima.
- **Por delante pasa a la altura de los pies**: ya no cruza por la cara ni el pecho (y se vuelve semitransparente si se acerca al cuerpo).
- **Sombra en el suelo** bajo cada arma flotante.
- **Giro más lento** (una vuelta cada 7 s en vez de 4,5 s).
- **Se quedan quietas al disparar** su ráfaga y retoman el giro al recargar (nunca se paran justo delante del cuerpo).

## 1.0.7 — Las armas flotantes ya no tapan al Gunmancer (capa 1.0.7)
**Llega como capa 1.0.7** desde **Opciones → Actualizador**. Hay que reiniciar.

- **Armas flotantes más separadas**: giran a 1,7 veces la distancia de antes, a los lados del Gunmancer en vez de encima.
- **Ajustable** en Opciones → Mod Plus → «Distancia de las armas flotantes» (de 1, pegadas como antes, a 2,5).
- Cuando una pasa por delante del cuerpo se vuelve **semitransparente**, así siempre se ve al personaje.
- Los disparos salen desde donde está cada arma.

## 1.0.6 — La guía dice de dónde sale cada material (capa 1.0.6)
**Llega como capa 1.0.6** desde **Opciones → Actualizador**. Hay que reiniciar.

- **Arreglo: la guía no llevaba a la madera.** En el Imperium no hay depósitos de madera: solo la suelta el **saqueador**, que sale desde el minuto 8. La guía se quedaba sin objetivo.
  - Ahora **cada material dice de dónde sale en tu región**: depósitos del mapa, qué enemigos lo sueltan y desde qué minuto (5 %, las élites siempre), fallas del Caos y jefes (caos), cualquier enemigo (vitae) y en qué estación de la Torre se procesa (carbón, acero, plomo, sal, lingote de cobalto…).
  - Si **no sale en esta región**, dice en cuál buscarlo.
  - Los materiales que **se consiguen aquí van primero**.
  - Si el material de turno **aún no aparece**, el halo pasa solo al siguiente que sí tiene dónde ir (y lo avisa). Si lo eliges tú tocando el panel, respeta tu elección.
  - El halo sigue al enemigo que lo suelta **aunque esté lejos** (flecha y minimapa incluidos).
- «Ponte en marcha» ya no parece atascada: «Termina esta partida (ganando o perdiendo): se cumple al acabar».
- En horizontal el panel de la guía pasa a la izquierda: arriba tapaba los avisos.
- `_test/guia.gd` comprueba la fuente de los 14 materiales.

## 1.0.5 — La Armería: entrenamiento por arma y pasivas del Armero (capa 1.0.5)
**Llega como capa 1.0.5** desde **Opciones → Actualizador**. Hay que reiniciar.

- **Armería en la Torre** (nueva estación, en «La Torre»): entrena cada **familia de arma para siempre** con arcana. Al encontrar esa arma en la partida ya llega mejorada.
  - Cinco aspectos: **tambor** (+15 % de balas, al menos +1), **recarga** (−6 %), **cadencia** (+6 %), **alcance** (+6 %) y **precisión** (−12 % de dispersión) por nivel.
  - **Carencias detectadas solas** comparando cada arma con la mediana de todas: salen marcadas, cuestan un 40 % menos y llegan a **nivel 8** (el resto, a 5).
  - Ejemplos: el trabuco, tambor, alcance y precisión; la carabina, tambor, recarga y cadencia; la varita cañón, tambor y cadencia; el Esquirol, recarga. La pistola y la varitralladora salen equilibradas.
  - Precio: 40 arcana + 40 por nivel (24 + 24 si es carencia).
- **Pasivas del Armero en la partida**: el Joven Joshua vende 2 pasivas en cada visita. Primero las que cubren las carencias de tus armas (recarga y cadencia); si no, vida, regeneración, movimiento o fuerza. Cada pasiva comprada en la partida sube un 50 % el precio de las siguientes (se guarda con la partida).
- Prueba nueva `_test/armeria.gd`.

## 1.0.4 — Guía de misión y materiales (capa 1.0.4)
**Llega como capa 1.0.4** desde **Opciones → Actualizador**. Hay que reiniciar. Se activa en **Opciones → Mod Plus → Guía de misión y materiales**.

- **Diario guiado**: el panel de la guía muestra la primera misión sin cumplir (en el orden del original) y su paso, con **qué hacer exactamente**:
  - a quién derrotar y en qué región sale («Mata al jefe final del Imperium, minuto 30»);
  - qué llevar y a quién («Consigue Madera 0/8, Lingote de hierro 0/4 y llévalo a Darnaby»);
  - con quién hablar en la Torre, qué construir, qué escanear o qué cartel completar.
- **Materiales clave en orden**: primero lo que pide el encargo que aceptaste; luego lo que falta para el edificio más barato por subir en la Torre. Cada uno con su contador («Lingote de hierro 3/10»).
- **El halo te lleva**: anillos de luz dorados en el suelo desde el Gunmancer hasta el objetivo (rojo si es el jefe), **columna de luz** sobre él, **flecha dorada en el borde** con los metros y **línea y marca en el minimapa**.
  - Objetivo: el paso de la misión si está en este mapa (el jefe, el NPC, algo por escanear, el cartel); si no, el material. **Tocar el panel cambia de objetivo** (misión → material 1 → material 2…).
  - Va al depósito del mapa más cercano que da ese material o al enemigo que lo suelta. Si en esta región no sale, dice dónde abunda.
- **Ir solo** (opcional): sin tocar el joystick, el Gunmancer camina hacia el objetivo y se para a pelear si lo rodean 8 enemigos. Tocar el joystick devuelve el control.
- El panel se mueve y escala en el editor de HUD.
- Prueba nueva `_test/guia.gd`; `_test/captura.gd` acepta `guia`.

## 1.0.3 — HUD dinámico (capa 1.0.3)
**Llega como capa 1.0.3** desde **Opciones → Actualizador**. Hay que reiniciar.

- **HUD dinámico** (Mod Plus, apagado por defecto):
  - **El arma cambia sola**: si la de la mano recarga o no tiene balas, pasa a la mano la que sí tiene. Con un jefe cerca, la más fuerte (daño por segundo de su ciclo de tambor y recarga). Sin cambios seguidos (espera 1,5 s).
  - **El botón de cambio de arma se oculta.**
  - **El tambor solo aparece** al recargar, al cambiar de arma o al cargar balas, y se desvanece a los 2 s. Oculto, no tapa el joystick ni los toques.
  - El editor de tambor sigue en la pausa y en el editor de HUD se ve todo.
- Prueba nueva `_test/hud_dinamico.gd`.
- **Pendiente** (anotado en el roadmap): re-renderizar las partículas del original necesita los archivos del cliente; el límite de 60 s del actualizador está en `actualizador.gd`, que no viaja en capas: va con la APK de la 2.0.

## 1.0.2 — Estilo adaptativo (botón ADAPT) y tienda sola (capa 1.0.2)
**Llega como capa 1.0.2** desde **Opciones → Actualizador**. Hay que reiniciar.

- **Botón ADAPT en la partida**, junto a AUTO: prende o apaga el estilo adaptativo en plena pelea (al prenderlo también activa las mejoras automáticas).
  - Con poca vida (menos del 45 %) elige **Defensa**.
  - Con un jefe cerca, **Potencia**.
  - Si te rodean 15 enemigos o más, **Elementos**.
  - Si no, el estilo que tengas elegido.
  - Prefiere las mejoras que **completan un combo** con lo que llevas en el tambor: aceite y fuego, chispa y aceite, agua y rayo, agua y frío.
  - Avisa cuando cambia de estilo. Se mueve y escala en el editor de HUD como las demás piezas.
- **Tienda sola** (Opciones → Mod Plus o el panel AUTO): al tocar la forja del Armero compra lo que te conviene sin abrir la tienda ni parar la partida.
  - Usa la misma puntuación que las mejoras automáticas.
  - Pociones solo si caben en el cinturón y te sobra oro.
  - Encantamientos solo si la ranura está vacía o mejoran lo que llevas.
  - Avisa lo que compró.
- Prueba `_test/auto.gd` ampliada (adaptativo, botón ADAPT y tienda sola).

## 1.0.1 — Las balas se ven otra vez (capa 1.0.1)
**Llega como capa 1.0.1** desde **Opciones → Actualizador**. Hay que reiniciar.

- **Balas invisibles en el estilo Original (el de serie):** la bala solo se pintaba con la partícula del original, y varias son casi transparentes (la básica es un punto rojo de 6 px; la de frío casi no se nota). Ahora el cuerpo de la bala va siempre, con su color de elemento, y la partícula del original encima. En Remaster no cambia nada.
- Prueba nueva `_test/bala_visible.gd`: dispara 5 familias en los dos estilos y comprueba en la imagen que se ven.

## 1.0 — Versión estable (capa 1.0, con la 0.25)
**Llega como capa 1.0** desde **Opciones → Actualizador** (trae la 0.25 y la 1.0). Hay que reiniciar.

- **La campaña completa en orden**, comprobada de principio a fin con la prueba nueva `_test/campana10.gd`:
  1. el Imperium, la Ciénaga, los Yermos y el Mar Yermo, cada región con su Jinete como jefe final (Isa, Orión, Kolanna y Talia);
  2. ganar una región abre la siguiente, y la Torre queda entre partida y partida;
  3. vencer a los cuatro Jinetes abre la invocación del **Heraldo del caos**;
  4. su alma fracturada abre **el Oculus**;
  5. **el Dios exiliado** da el final bueno o el malo.
- **Música del final del original**:
  - el Oculus: *The Space Between*;
  - la pelea con el Dios exiliado: *The End of All Things*;
  - final bueno: *One Horizon*; final malo: *Hard Pill*;
  - la Torre: *The Ballad of Hilda*;
  - la **fanfarria** al vencer a un jefe, y la del Man-o-War al vencer al Heraldo.
- **Las armas flotantes apuntan al jefe** que tengan a su alcance (de partida, de evento del Caos o de Sin Fin). La pistola sigue con el enemigo más cercano. Se apaga en Opciones.
- **Balance revisado con el bot**:
  - los jefes finales caen en 26–56 s y las 4 regiones se ganan;
  - los jefes de evento del Caos, en 20–114 s, y los de región, en 37–132 s.
  - Detalle en `docs/BALANCE.md`.
- **Pruebas automáticas sin fallos**: las 30 de `_test/todas.sh`, la de estrés y las dos del bot (36 y 8 min).
- Herramienta `tools/audio_10_final.py`.

## 0.25 — Revisión antes de la 1.0 (llega en la capa 1.0)
- **Comparación completa con el original** en `docs/COMPARACION.md` (`tools/auditoria/comparar_025.py`, sobre el volcado del cliente). Ya está todo lo jugable del original:
  - enemigos de las 4 regiones, del Caos, pistoleros y nigromancia;
  - balas, pólvoras, pociones, encantamientos y los 66 modelos de arma.
  - Falta solo lo planeado para más adelante: el equipo cosmético (*glamours*, 1.2.1) y las mezclas de música alternativas.
  - Lo que el original dejó a medias no cuenta: el antídoto y la limpieza con nombre provisional, los colgantes de la nigromancia con ataques provisionales y el encantamiento marcado como obsoleto.
- **Rape veloz** (el `landAnglerSpeeder` completo, que escupe): era el único enemigo del original que faltaba. Sale en el Mar Yermo desde el minuto 22.
- **Balance de las 4 regiones y las 5 dificultades con el bot**: `_test/matriz.sh`, resultados en `docs/BALANCE.md`. El tiempo medio vivido en 12 min pasa de 2 min 20 s a 7 min 50 s.
  - La dificultad entra poco a poco: la vida y el daño extra van del 30 % en el minuto 0 al 100 % en el minuto 8.
  - Los jefes y élites solo reciben el 60 % de la vida extra de la dificultad.
  - Los primeros 6 minutos los enemigos normales pegan menos (del 55 % al 100 %).
  - Las manadas de vulfs y cachorros crecen con los minutos (1 animal y uno más cada 3 min). Antes salían enteras desde el minuto 0.
  - En el Mar Yermo el rape joven sale desde el minuto 1, en grupos aparte.
  - **Jefes en peleas de 20 a 90 s**:
    - vida de los jefes ×2,6 (antes ×3);
    - jefes de evento del Caos ×0,6;
    - los primeros jefes de evento de la partida salen con la mitad de vida (llega al 100 % en el minuto 20);
    - Mecaguardián 1900, Reina rape 2400, Liche 800 y Zyra ×0,25.
- **Visibilidad**: los árboles, muros y rocas altas que tapan al Gunmancer se vuelven translúcidos. Revisado con capturas: HUD de Sin Fin, la noche y el móvil en vertical.
- **Rendimiento**: la prueba de estrés sigue igual (220 enemigos y 600 balas a menos de 5 ms por cuadro), también con la noche y las capas de música.
- **El acumulado nuevo de capas se deja para la 2.0**:
  - hoy pesaría 170 MB, por encima del límite de 100 MB de GitHub;
  - el actualizador actual corta una descarga a los 60 s;
  - quien ya juega no lo necesita (tiene todas las capas).
  - La 2.0 trae la APK optimizada de menos de 100 MB y las capas directamente sobre ella.
- Nueva prueba `_test/revision25.gd`. La captura admite `modo=` y `noche`.

## 0.24 — Modo Sin Fin (capa 0.24)
**Llega como capa 0.24** desde **Opciones → Actualizador**. Hay que reiniciar.

- **Modo Sin Fin**: oleadas del Caos que no acaban. Se elige en la ventana de la región → **El Caos → Modo Sin Fin**. Se abre al ganar una partida en cualquier región.
  - Cada oleada dura 40 s, con 8 s de descanso entre una y otra.
  - Salen los **15 grupos de los desafíos del Caos del original** (`chaos-entitytable` Challenge 01–05), en 5 escalones:
    1. ácaros;
    2. ojos;
    3. devoradores;
    4. emisarios;
    5. testigos.
  - Cada 4 oleadas sube un escalón. Cada oleada trae más grupos y enemigos con más vida y daño.
  - **Un jefe cada 5 oleadas**: Jynx, Bill, el Constructo, el Liche, Snarl, Lanudo, la Reina rape, el Mecaguardián y el Heraldo. Cada vuelta tienen más vida.
  - Los enemigos normales de la región siguen saliendo. No hay jefe final ni reloj del Caos: la partida acaba al morir.
  - Arcana extra: 6 por oleada y 25 por jefe.
  - El HUD muestra la oleada y lo que queda de ella en lugar del reloj del Caos.
- **Récord por región y ranking local**: los 10 mejores, con oleada, región, tiempo, bajas y fecha. Se ven en la ventana del Caos y al acabar la partida.
- La oleada se guarda al salir y se recupera al continuar.
- Balance con el bot (sin morir a propósito): llega a la oleada 15 en 12 min las 5 veces, y muere hacia la oleada 43 (34 min).
- Herramienta `tools/sinfin_24.py` (lee las chaos-entitytable del volcado). Nueva prueba `_test/sinfin24.gd`. El bot admite `sinfin`.

## 0.23.2 — Audio restante (capa 0.23.2, con la 0.23 y la 0.23.1)
**Llega como una sola capa 0.23.2** desde **Opciones → Actualizador** (trae la 0.23, la 0.23.1 y la 0.23.2). Hay que reiniciar.

- **Música por capas del original**, como los parámetros de FMOD. Cada tema de región suena con sus capas sincronizadas:
  - **tambores de combate** (12 temas): suben con los enemigos cerca y a tope con un jefe;
  - **lamentos del Caos** (14 temas): suben cuando el reloj del Caos se acaba y a tope con el Caos libre;
  - **versión de noche** (14 temas): el tema cambia a su versión nocturna en el mismo punto.
  - Las capas se funden en 1,5 s. Se apagan en Opciones → Mod Plus.
- **Ciclo de día y noche** ligero: 4 min de día y 1,5 min de noche.
  - La noche tiñe el mapa de azul (el HUD no) y suenan las señales de anochecer y amanecer del original.
  - De noche salen más grietas del Caos y se gana un 10 % más de experiencia.
  - Va con el reloj de la partida, así que se respeta al continuar. Se apaga en Opciones → Mod Plus.
- **Sonidos nuevos del original**:
  - Torre: construir, Horno, compostador, evaporador, caldero, costura e investigación;
  - Caos: despierta, retrocede y grietas que se abren;
  - mapa: altar, fragmentos de mundo, libros y NPC;
  - voces de los esqueletos y de la bomba de baba.
- Herramienta `tools/audio_232.py` (noche a 44 kb/s; capas a 24 kb/s mono, para que pesen poco).
- Nueva prueba `_test/audio232.gd`.

## 0.23.1 — Mundo restante
- **Procesado en la Torre** (sección nueva, cada estación con sus recetas del original):
  - **Horno** (con el edificio): carbón, acero y plomo;
  - **Horno de hechicero** (receta investigada): lingotes de cobalto y la forja de **planos de armas raras**;
  - **Compostador**: vitae;
  - **Evaporador**: sal y helecho.
  - Recursos nuevos: carbón y lingote de cobalto.
- **Abismos y puentes** (`region-chasm`): grietas en el suelo por región, con puente el 75 % de las veces.
  - No se pueden cruzar salvo por el puente.
  - Un enemigo normal empujado dentro cae al vacío; jefes y élites salen despedidos fuera.
- **Esqueletos del original** (Spine): montones de huesos que se levantan al acercarte (rompedores y constructores). Si los vences, dan cofre y oro.
- **Bomba de baba** nueva, que sale también cuando el Caos está libre.
- **Altar de mapa animado** (se activa y queda usado).
- **Emboscadas del original** por región, con su texto y, a veces, desde un barco.
- Nueva prueba `_test/mundo231.gd`.

## 0.23 — Contenido restante I
- **Balas nuevas**: reparación (x3 contra el Caos y limpia sus charcos), electrochoque I–V, vida (te cura), resurrección (convierte enemigos débiles en aliados) e invocar barro.
- **14 familias de pólvora más** (74 jugables): curación progresiva, empuje inicial, rastreo caótico y ondulante, aceite conductor, atravesar, quitar miedo, fuego o veneno, estasis y duración y vida de lo invocado, estelas de orden y de barro.
- **Armas de jefe**: Propagaplagas (Orión), Martillo de Solus (Kolanna), Tercer ojo (Talia) y Acusación (Osiris, del mago en ámbar). **Wallace** con fases.
- **41 armas raras**: se aprenden con planos (cofres de hierro y piedra, o forja) y salen desde el nivel 12. Esquirol y Revientacultos llegan a 5 niveles.
- **Estaciones de investigación de elemento** (+6 % al elemento cada una) y **venenos** en el caldero (veneno mental y venenos II–IV).
- Nueva prueba `_test/contenido23.gd`.

## 0.20.1 — Pulido de historia y jefes (capa 0.22.2)
**Llega como capa 0.22.2** desde **Opciones → Actualizador** (sale después de la 0.22.1, así que la capa lleva un número mayor). Hay que reiniciar.

- **Marcos de viñeta del original**: el diálogo usa el marco de cada NPC (Hilda, el Criptomante, el Bardo y el mago en ámbar), negro con su adorno, estirado sin deformar las esquinas y con su rabito. La viñeta de cómic blanca sigue en Opciones → Mod Plus.
- **Voces de los NPC**: cada línea suena con sílabas del banco FMOD del original:
  - sílabas genéricas, y más rápidas para las mecanas (Darnaby, Marnaby, Barnaby, Faunaby);
  - la voz del Bardo y los pitidos del Criptomante;
  - gruñidos de Talia y Kolanna, y la voz del Caos para el Dios exiliado.
  - Se apagan en Opciones → Mod Plus.
- **Encargos de los NPC** con sus diálogos del original (el NPC lo pide, te dice cuánto llevas y lo entrega):
  - **Hilda**: 10 lingotes de hierro de chatarra y luego 150 de arcana. Te da el **cañón de mobiliario** (escaneas un 25 % más rápido) y el **Horno** construido.
  - **El Armero**: escanea pistoleros de tres cultos para recuperar sus planos. Te hace un **20 % de descuento** para siempre.
  - **Darnaby**: fabrica el Creasuelos (madera y hierro) y vuelve al Imperium. **Lo liberas** y se muda a la Torre.
  - **Faunaby**: 8 escaneos nuevos. Da ojos, helecho y arcana.
  - **Barnaby**: el sombrero de corsario (sal y pelaje). Te unes a su tripulación: cobalto y arcana.
  - **El Tabernero** (Viejo Joshua): suministros para la taberna (helecho y madera).
  - Las misiones de Darnaby, Faunaby y Barnaby ahora se cumplen con su encargo.
- **Snarl, Bill y Jynx con IA propia por fases**:
  - **Jynx** (la Madre de todos los aojatos): embestidas, crías y maldición en espiral;
  - **Bill**: embestidas, pisotones y crías de cabricornio;
  - **Snarl**: aliento helado en barrido, salto y su manada de cachorros.
  - Salen en su minuto de siempre (Imperium 10 y 20, Yermos 15) y cuentan para el Grimorio.
- **Constructo de la archimaga**: minijefe del Imperium (minuto 17) con pisotón, mecanas y disparos en espiral.
- **Inicio de partida revisado**: el bot de 8 minutos moría en 3 de cada 10 partidas, entre los minutos 4 y 5.
  - Las grietas de emboscada del Caos salen desde el minuto 4 (antes, desde el 1:30).
  - El primer minijefe sale en el minuto 7 (antes, en el 5) y los minijefes tienen x6 de vida (antes, x8).
  - Ahora muere en 1 de cada 10, y solo con armas sin mejorar.
- Los encargos y sus premios se guardan en la Torre (`historia.encargos` y `historia.bonos`).
- Nueva prueba `_test/npc201.gd`.

## 0.22.1 — Grimorio
**Llega como capa junto a la 0.22** desde **Opciones → Actualizador**. Hay que reiniciar.

- **El Grimorio**, la enciclopedia de la Rotura (estación nueva de la Torre), con 6 páginas:
  - **Enemigos** (55; los pistoleros de cada culto van juntos): se descubren al escanearlos;
  - **El Caos** (8): escanear sus criaturas, vencer al Heraldo y a los jefes de evento;
  - **Jefes** (19, con los minijefes): vencerlos (y escanear a los minijefes);
  - **Aliados** (17): hablar con los NPC, encantar a los Jinetes, las piezas del Batel;
  - **Edificios** (9): construir las salas de la Torre;
  - **Libros**: los leídos en la Biblioteca.
- Cada entrada lleva su dibujo (primer cuadro del esqueleto o retrato del cliente). Las que no conoces salen en silueta con «???».
- **Porcentaje por página y total**. Cada página da **+1 % de su bono** al llegar al 25, 50, 75 y 100 %: experiencia (enemigos y libros), oro (jefes y edificios) y vida máxima (Caos y aliados). Se suma a los bonos de la Torre.
- Nueva prueba `_test/libros.gd` (libros y Grimorio).

## 0.22 — Libros
- **Los libros del original**: 49 con texto real del cliente.
  - El cliente tiene 58 huecos, pero los demás están vacíos o son de relleno («Cuerpo cuerpo», «nulo»).
  - Por escuela: alquimista, biblioteca general (la Guía Gladwell y sus 4 volúmenes, los diarios de Hilda...), mago, hechicero y brujo.
  - También diarios y cartas (Marcus el Magnífico, Flora, Orión, el archimago Xavier, Alchemi, el Criptomante, el Diario del Caos) y los 5 carteles de «Se busca».
- **Atriles en el mapa** con los sprites del cliente (libro de la creación, de la destrucción, de la transformación, de la corrupción y pila de libros):
  - dos por partida, de las escuelas de la región;
  - con flecha en el borde de la pantalla;
  - al acercarte te llevas el libro (el atril general te da el volumen de esa región).
- **Carteles de «Se busca»**: al vencer o encantar a un Jinete, su cartel; con los cuatro, el de Hilda.
- **Biblioteca** (estación nueva de la Torre): libros por escuela, leídos y por encontrar.
- **Lector**: el texto sobre el pergamino del diario del original; los carteles, sobre el cartel con el dibujo del Jinete. Flechas para pasar de libro y cabe en vertical y en horizontal.
- **Premios**: cada libro da 20 de arcana la primera vez que lo lees. Cada escuela completa da un bono permanente (+3 o +4 % de oro, experiencia o vida máxima).

## 0.20 — NPC e historia I
**Llega como capa** desde **Opciones → Actualizador**. Hay que reiniciar.

- **Viñeta de cómic** para todos los diálogos (como MagicCraft 2.1.4):
  - retrato del NPC del cliente y viñeta blanca con borde y rabito hacia él;
  - la viñeta crece hacia arriba con el texto y nunca se sale de la pantalla (si no cabe, la letra se achica);
  - el texto sale letra a letra; tocar lo completa o pasa a la siguiente línea; botón **Saltar**;
  - pausa la partida mientras se habla; funciona en vertical y en horizontal, con mando (aceptar y cancelar).
- **Los diálogos del original en español**: 436 líneas en 122 conversaciones (las de una línea que iban seguidas se juntan).
  Cada NPC dice la siguiente que te toca según la etapa de la historia (Jinetes vencidos o encantados, alma fracturada, Dios exiliado); si no queda ninguna, saluda.
- **Habitantes de la Torre** (sección nueva de la Torre):
  - Hilda, el Criptomante, Joven Joshua el Armero, el Batel del Vacío, el Tablón de recompensas;
  - los que se mudan desde el mapa: el Último bardo, Darnaby (cuando lo rescatas) y el mago en ámbar;
  - los Jinetes que encantes;
  - «¡Tiene algo que contarte!» cuando hay conversación nueva.
- **NPC en el mapa**: uno por partida, entre los minutos 2 y 7, con su flecha en el borde de la pantalla y su «!»:
  - el Bardo y el mago en ámbar (raro) en cualquier región; Darnaby en el Imperium;
  - la Abuela, el Viejo Joshua (Tabernero) y Faunaby en el Páramo; Marnaby y el Viejo bárbaro en los Yermos; Barnaby en el mar Árido;
  - hablar con ellos da 25 de arcana.
  - Se apaga en Opciones → Mod Plus.
- **Los Jinetes hablan antes de pelear** la primera vez (Isa, Orión, Kolanna y Talia, con sus diálogos del original).
- **Encantar a los Jinetes**: una bala de Encanto con su vida por debajo del 20 % los convence. Dicen sus líneas del original, la pelea se gana y pasan a vivir en la Torre.
- **El Batel del Vacío**: cada jefe de evento del Caos suelta, una vez por región, una pieza (vela, globo, timón y cuaderno de bitácora).
- **Las 16 misiones de la historia** (ventana «Historia» de la Torre), con sus pasos, comprobados con tu progreso, y su premio en arcana: Mago sin arma, Introducción a la cañomancia, La Torre, La Primera edición, los cuatro Jinetes, Puerta del caos, Hacia el Oculus, Encuentra a Hilda otra vez, La forjadora de mecanas, Moda encantada, Barnaby, Faunaby y Se busca vivo o muerto.
- **Cinemáticas** con botón Saltar:
  - la llegada al Oculus;
  - **final bueno** (los cuatro Jinetes encantados y el Batel reparado);
  - **final malo** (Hilda se sacrifica) al vencer al Dios exiliado.
  - En Opciones → Mod Plus: apagarlas o verlas solo la primera vez.
- Nueva prueba `_test/historia.gd`.

## 0.19 — Jefes originales II
**Llega como capa** desde **Opciones → Actualizador**. Hay que reiniciar.

- **Talia la Visionaria, la Cazadora ciega**, jefa final del mar Árido, con su esqueleto Spine y 3 fases:
  - golpe de bastón en área, disparo de francotiradora con línea de aviso, granadas, teletransporte junto a ti y salto;
  - en la fase 3 llama a sus cazamagos;
  - al entrar dice sus frases del original («Tú.», «¿Empezamos?»);
  - su prueba de caza da el Revientacultos de Fidrow.
- **El Heraldo del caos es ahora el Man-o-War del original** y crece con el nivel de Caos: cría, joven, adolescente y adulto. Ataca con zarpazos, rayo, vómito, huevos de ácaro y embestidas.
- **Invocar al Heraldo del caos** (botón «El Caos» de la ventana de regiones):
  - se abre al vencer a los cuatro Jinetes (Isa, Orión, Kolanna y Talia);
  - el jefe final de la partida pasa a ser el Heraldo adulto en su sala;
  - al caer suelta el **alma fracturada**.
- **Hacia el Oculus: Caos, el Dios exiliado** (el Caos verdadero):
  - se abre con el alma fracturada;
  - la partida empieza con Caos nivel 3 y menos tiempo;
  - el jefe final tiene 4 fases y sus dos manos, que alternan puñetazos en área y rayos de la palma y vuelven en cada fase;
  - ataca con vómito de Caos en espiral, zonas de fuego, hielo, rayo y veneno, y un rayo espacial que barre la sala.
- **Jefes de evento del Caos**:
  - cada 5 minutos (desde el minuto 7) se abre una grieta de evento cerca de ti;
  - al acercarte, romperla o pasados 12 s, eclosiona en un jefe de evento: Lanudo, el Consejo de liches (tres liches), la Reina rape o el Mecaguardián;
  - al vencerlo, el Caos retrocede 1:30 y sueltan una prueba de caza de la región.
- **Arreglo de las animaciones de la 0.18**: el script de render perdía una animación por esqueleto. Ahora Orión tiene sus tentáculos (ataque nuevo: brotan bajo tus pies tras el aviso) y su ráfaga propia, Kolanna su salto e Isa su aviso de embestida. Los cuatro Jinetes tienen animación de llegada.
- El render de Spine ya no se rompe con los cuadros que dejaban a cairo en error: los repite.
- Nuevas pruebas en `_test/jefes.gd`: Talia, modos, Heraldo, Dios, manos y jefes de evento.

## 0.18 — Jefes originales I
**Llega como capa** desde **Opciones → Actualizador**. Hay que reiniciar.

- **Tres jefes finales del original**, cada uno con su esqueleto Spine renderizado, 3 fases y su sala:
  - **Isa Gladwell, la mecantadora** (Imperium): escopetazos, embestidas, torretas y autómatas; en la fase 3 también gira.
  - **Orión, el Mago Desquiciado** (Fell): granadas, ráfagas de ametralladora, giros y embestidas.
  - **Kolanna, la Heredera que Abdicó** (Wastes): disparos, mortero, saltos con onda de choque y zonas de hielo.
- **Fases**: al bajar del 66 % y del 33 % cambia de fase. Durante el cambio es invulnerable un momento y sus ataques ganan proyectiles y ritmo.
- **La sala del jefe**: al aparecer el jefe final se cierra un círculo (radio 640) del que no se puede salir. Se abre al derrotarlo.
- El jefe final que había antes en esas regiones pasa al minuto 27 como élite, para que no se pierda.
- **Minijefes del original** en los minutos 5 y 17 de cada región:
  - Imperium: Cazamagos y Constructo oscuro;
  - Fell: Rrrana y Phibb el grande;
  - Wastes: Colmillolargo y Gunslinger del Cobalto;
  - Barren Sea: Gallows, crustáceo del patíbulo, y Gunslinger del Acero.
  - Cada uno suelta una prueba de caza de su región.
- **Pruebas de caza propias** de Isa, Orión y Kolanna (iconos del cliente). En la Mecana dan su arma para la Mesa de carga (Wallace, minigun y Corona roja), el doble de arcana y recursos.
- Lo que faltaba (tentáculos de Orión, salto de Kolanna, aviso de Isa) era un fallo del render, arreglado en la 0.19.
- Nueva prueba `_test/jefes.gd`.

## 0.17 — El Caos
**Llega como capa** desde **Opciones → Actualizador**. Hay que reiniciar.

- **Reloj del Caos** (pieza nueva del HUD con el reloj de arena del original; se mueve con el editor):
  - cuenta atrás de 15 minutos, con los avisos del original («El caos está creciendo…», «El fin está cerca…»);
  - lo hacen retroceder las grietas latentes (2 min), las grietas de emboscada, las recompensas, los fragmentos, los jefes y los **sifones de caos**.
- **Niveles de Caos por fragmento**: cada fragmento de mundo sube uno (hasta 5). Por nivel, el reloj corre un 10 % más rápido, los enemigos tienen un 8 % más de vida y daño, y el premio de la partida sube un 10 %.
- **¡El Caos ha despertado!** (animación del Spine chaos-has-awoken):
  - al llegar a cero, los enemigos nuevos salen un 30 % más fuertes, llegan ácaros y ojos del Caos sin parar y aparece el **Heraldo del caos**, un jefe con su barra;
  - si lo derrotas en 2 minutos, el Caos retrocede 6 minutos y sube un nivel;
  - si no, **el Caos devora el mundo** y vuelves a la Torre con todo lo que llevabas (no cuenta como victoria).
- **Grietas de emboscada** (Spine ambush-rift del original): se abren cerca cada 2,5 min, y el doble de veces en los picos de Caos. Sueltan ácaros hasta que las rompes, y romperlas frena el Caos.
- **La baba del Caos**: el devorador del caos (la babosa del original) va dejando charcos que hacen daño de Caos. El encantamiento «Reducción de daño de caos» lo reduce.
- **Sifones de caos** (pequeño y grande; el «enorme» no existe en el original y sigue fuera): ya funcionan. Salen en el Armero, se preparan en el Caldero con corazones del Caos y las pociones automáticas los beben cuando queda poco.
- La pantalla final muestra el nivel de Caos y su premio.
- Se apaga en Opciones → Mod Plus → Reloj del Caos.
- Lo que no está: en los textos del cliente no hay ningún «Acólito», así que este papel lo hacen el Heraldo y las criaturas del Caos que ya había (ácaros, ojos, testigos, emisarios).
- Nueva prueba `_test/caos.gd`.

## 0.16 — Recompensas y desafíos
**Llega como capa** desde **Opciones → Actualizador**. Hay que reiniciar.

- **Pruebas de caza del original** (nombres e iconos del juego):
  - los objetivos de recompensa sueltan la **prueba de caza de su región** (un 20 % de las veces, o siempre con 2 desafíos o más, la **prueba de caza dorada**);
  - el jefe final suelta una **prueba de caza de jefe**;
  - se guardan aunque caigas.
- **Mecana de recompensas** (nueva estación de la Torre, con su sprite y sus frases del original) para canjearlas:
  - **De región**: recursos de la región, arcana y, a veces, una receta de poción nueva para el Caldero.
  - **Dorada**: arcana, Caos y vitae, más un encantamiento nuevo para la Máquina de coser.
  - **De jefe**: un arma especial nueva para la Mesa de carga (Corona Roja, Wallace, Esquirol, Revientacultos…), arcana y Caos.
- **Tablón de objetivos** (estación de la Torre):
  - 3 contratos con región, objetivo (cazar recompensas, matar al jefe de un minuto, sobrevivir, escanear, bajas o fallas), desafíos y premio;
  - uno activo a la vez, que se aplica solo al jugar en su región, y avisa al cumplirlo;
  - se renuevan por 10 de arcana.
- **Desafíos con multiplicador**, en la ventana de región («Desafíos x1.00»):
  - enemigos rápidos, duros o con golpes fuertes, élites a montones, sin pociones, sin Armero, sin curación y cañón de cristal;
  - cada uno multiplica la arcana y los recursos de la partida, y se suman con los del contrato.
- **Misiones por región**: 7 en cada una, de una sola vez (jefes, ganar, ★★★, cazar recompensas, cumplir un contrato, ganar con desafíos). Se ven en la ventana de región y en el Tablón.
- La pantalla final lista pruebas, contrato, misiones y el multiplicador; el texto va con scroll, y en horizontal los botones van en fila.
- El signo «×» no existe en la fuente del original y salía como un cuadro: ahora se escribe «x».
- Nueva prueba `_test/recompensas.gd`.

## 0.15 — La Torre II
**Llega como capa junto con la 0.14** desde **Opciones → Actualizador**. Hay que reiniciar.

- **Planos: construir y mejorar 9 salas** con recursos y arcana, cada una con su sprite del original:
  - Biblioteca: +5 % de experiencia por nivel;
  - Armería: +1 recámara en el arma inicial por nivel;
  - Jardín: +4 % de vida máxima por nivel;
  - Horno: +6 % de oro por nivel;
  - Altar de resurrección: vuelves a la vida una vez por partida, con la mitad de la vida;
  - Almacén: +2 huecos en el baúl y en el almacén por nivel;
  - Sastrería: +1 encantamiento cosido al empezar por nivel;
  - Laboratorio: te devuelve el 8 % de la arcana de cada investigación por nivel;
  - Observatorio: +50 % de arcana al escanear por nivel.
- **Decoración** (versión ligera): 8 huecos para colocar 26 piezas del original (estatuas, librerías, maceteros, matraces, cuadro, lámpara de almas…). Cada hueco ocupado da +0,5 % de experiencia y oro.
- **Tienda de la Torre** (arcana):
  - decoración;
  - paquetes de recursos;
  - **Cinturón ampliado**: +1 poción preparada al empezar, 2 niveles;
  - **Polvorín**: empiezas con 2 pólvoras del almacén.
- **31 logros** (partidas, victorias, cada región, ★★★★★, bajas, jefes, nivel, escaneos, recursos, construir, decorar, pociones, pólvoras, arcana). Dan arcana, recursos o decoración que no se vende en la tienda; se avisan en la pantalla final y en la Torre.
- Las salas construidas se ven en la Torre.

## 0.14 — La Torre I

- **La Torre**: nuevo botón en el menú y en la pantalla final.
  - Es el campamento entre partidas, con las estaciones del original y sus sprites del cliente sobre el suelo de tablones de la Torre.
  - **Mesa de carga**: arma inicial y bala inicial (de las que ya encontraste), encantamientos cosidos que llevas y lo que se carga al empezar.
  - **Mortero**: muele pólvoras que ya conoces; van a la recámara del arma inicial en la próxima partida.
  - **Máquina de coser**: cose para siempre los encantamientos que ya encontraste; en la Mesa de carga eliges cuáles llevas.
  - **Caldero**: prepara pociones (la curativa débil desde el principio; las demás, al encontrarlas).
  - **Investigación**: los árboles de siempre.
  - **Baúl**: lo guardado y tus recursos.
  - **Escáner**: lo que escaneaste.
- **12 recursos del original** con sus iconos: hierro, plomo, acero, cobalto, mecana, helecho, pelaje, ojos, sal, madera, vitae y corazón del Caos.
  - Los enemigos sueltan el suyo (los pistoleros de hierro, hierro; los vulfs, pelaje; las mecanas, tripas de mecana…).
  - Las élites y los jefes sueltan más (los jefes, corazones del Caos); los depósitos del mapa dan su material; las fallas y los fragmentos dan Caos.
  - Al terminar, todo pasa a la Torre (también si caes).
- **Escanear**: al quedarte cerca de un enemigo, jefe u objeto del mapa que no conoces, el escáner del original lo apunta solo en 1,5 s y da arcana. Sale un ojo con el progreso encima.
- **Lo que sobra al acabar**: guardar las pociones en el baúl (3; el resto se vende) o venderlo todo barato (pociones y oro a arcana). Lo del baúl se lleva en la próxima partida.
- Lo que llevas al acabar (armas, balas, pólvoras, encantamientos y pociones) queda **conocido** para las estaciones.
- El menú principal pone los botones de dos en dos en horizontal (con la Torre ya no cabían).
- La partida guardada a medias también guarda los recursos y los escaneos.
- Nueva prueba `_test/torre.gd`.
- Simplificación honesta: la Torre es una pantalla de campamento, no un mapa por el que caminar como en el original.

## 0.13 — Guardado
**Llega como capa** desde **Opciones → Actualizador**. Hay que reiniciar.

- **3 ranuras de guardado** en Opciones → Guardado. Cada una con su progreso, su investigación y su partida a medias; se cambia con un toque. Tu progreso de siempre es la ranura 1.
- **Respaldo automático**:
  - se copia el progreso al abrir el juego y al terminar cada partida (se guardan los 8 últimos);
  - se restaura desde Opciones → Guardado;
  - restaurar, importar o borrar guarda antes un respaldo de lo que había.
- **Exportar / importar**: «Copiar TODO» (WAG2: las 3 ranuras, las opciones y el HUD) o «Copiar solo esta ranura» (WAG1, como antes). Importar acepta los dos.
- **Guardar a mitad de partida**:
  - en la pausa: **Guardar y salir**;
  - además se guarda sola cada minuto y al mandar la app al fondo o cerrarla;
  - en el menú sale **Continuar** con la región, la dificultad y el tiempo;
  - se guarda el jugador entero (armas, tambor, pólvoras, pasivas, encantamientos, pociones y efectos), el tiempo, el nivel, el oro, el mapa (la misma semilla y lo ya recogido) y los jefes vencidos;
  - los enemigos vuelven a salir al continuar; si guardaste con un jefe vivo, vuelve a aparecer.
- **Abandonar la partida** (en la pausa) pide confirmación y borra la partida guardada.
- Nueva prueba `_test/guardado.gd`: deja tus archivos como estaban.

## 0.12 — Automatización
**Llega como capa** desde **Opciones → Actualizador**. Hay que reiniciar.

- **Pociones automáticas** (de MagicCraft 2.1.7), en Opciones → Mod Plus → Automático o con el botón AUTO:
  - **Inteligente** (por defecto):
    - se cura por debajo del umbral (25, 40, 55 o 70 % de vida), con la poción que mejor cubre lo que falta;
    - café y poción de velocidad con un jefe encima o rodeado por 14 enemigos o más;
    - agua con 12 enemigos o más cerca;
    - antídoto con 3 pilas de veneno o más.
  - **Solo emergencias**: se cura solo con muy poca vida (25 %).
  - **No**: solo bebes tú.
  - Siempre puedes tocar una poción para bebértela tú.
- **Mejoras automáticas** (de MagicCraft 2.1.12), al subir de nivel y en los cofres. Vienen apagadas.
  - Primero sube lo que ya llevas, llena las recámaras vacías y te cura si vas con poca vida.
  - Después tira hacia tu **estilo**: Equilibrado, Elementos (fuego, hielo, veneno, rayo y sus pólvoras), Potencia (daño, fuerza, armas y recámaras), Invocaciones o Defensa (vida, regeneración y resistencias).
  - La tarjeta elegida brilla con «AUTO» un momento antes de aplicarse. Si tocas otra antes, manda la tuya.
- **Botón flotante AUTO** (arriba a la derecha):
  - abre el panel con mejoras, estilo, pociones y umbral;
  - dice «AUTO ✓» cuando eliges las mejoras en automático;
  - se mueve con el editor de HUD y se oculta desde Mod Plus.
- Con mando, la tarjeta de mejora con el foco ahora se ve resaltada.
- Nueva prueba `_test/auto.gd`.

## 0.11.2 — El Gunmancer con cada arma
**Llega como capa** desde **Opciones → Actualizador**. Hay que reiniciar.

- **El Gunmancer sostiene el arma de la mano con la pose del original**: Varitralladora, Trabuco, Carabina, Varita cañón, Esquirol y Revientacultos. Cada una tiene quieto, corriendo, de espaldas y retroceso al disparar.
  - Sale del sistema de apuntado del Spine original, mezclando sus capas: pose del cuerpo, sprite del arma, orden de dibujo y ángulo.
  - Al usar el cambio rápido de arma, el personaje cambia de pose.
  - La pistola, la Corona Roja y Wallace usan la pose de pistola de siempre.
- **Teletransporte**: al caer la bala teletransportadora, el Gunmancer aparece con la animación del original.
- **Victoria**: el Gunmancer celebra con el emote de victoria del original.
- Simplificación honesta: el original elige entre 5 ángulos de apuntado (arriba, diagonal, frente, diagonal abajo, abajo). Aquí hay 2, de frente y de espaldas, para no multiplicar por 5 el peso de las hojas.
- Herramientas:
  - `tools/spine/render.mjs` acepta capas (`anim1+anim2+...`);
  - `tools/spine/lote_armas.sh` genera las 6 armas.
- La auditoría de visibilidad revisa también los fotogramas del Gunmancer con cada arma.

## 0.11.1 — Animaciones del Gunmancer que faltaban
**Llega como capa** desde **Opciones → Actualizador**. Hay que reiniciar.

- **La esquiva ya usa la voltereta del original** (`actions/dash/dash-base-forward` y `-backward` del Spine del Gunmancer), al ritmo del salto y con la estela. En la 0.11 dije que no existía: era un error mío, el esqueleto sí la tiene; solo no la habíamos exportado.
- **Beber poción**: el trago del original (`actions/potion/drink-1-start`).
- **Cambio de arma**: el gesto del original (`aim-system/weapon-swap`).
- Al correr, la animación de andar va más rápida.
- `tools/spine/lote.sh` ya pide estas animaciones, y `render.mjs` las marca como de una sola vez.
- Quedan en el esqueleto para más adelante: teletransporte, emotes, sentarse, fantasma y las poses de cada arma (para el apuntado por arma).

## 0.11 — Controles avanzados
**Llega como capa** desde **Opciones → Actualizador**. Hay que reiniciar (trae código).

- **Esquiva del original**:
  - botón nuevo en el HUD con las **cargas** del juego (dos, que se recargan una a una en 1,6 s);
  - durante el salto no recibes daño; deja una estela y suena el *Dash Roll* del original;
  - los encantamientos de botas **Aumento de distancia al esquivar**, **Reducción de recuperación de esquivar** y **Caminante del vacío** ya funcionan (antes salían como «llega en la 0.13»).
- **Carrera**: mantener el botón de esquiva corre un 35 % más rápido. Mientras corres no disparas, pero las armas siguen recargando.
- **Apuntado manual (opcional)**, en Opciones → Mod Plus → Controles → *Segundo joystick*:
  - la mitad izquierda mueve y la derecha apunta y dispara, haya o no enemigos;
  - al soltarlo, las armas vuelven a apuntar solas.
- **Bala teletransportadora**: llega con el apuntado manual. Te lleva a donde cae (como mucho una vez por segundo). Solo sale en las mejoras si usas el segundo joystick o un mando.
- **Cambio rápido de arma**: botón del banco de carga del original, visible con 2 armas o más. La de la mano pasa al final y el tambor del HUD enseña la nueva.
- **Vibración** (el interruptor ya existía, pero no hacía nada): al recibir daño, al morir, al esquivar y cuando aparece un jefe. También en el mando.
- **Mando Bluetooth y teclado**:
  - stick izquierdo mueve, stick derecho apunta, A o RT esquiva (mantener: correr), Y cambia de arma, LB/RB/X/B beben las pociones 1 a 4, Start pausa;
  - en los menús, cruceta y A; el foco se pone solo en el primer botón (menú, región, mejora, pausa y final);
  - teclado: WASD, Espacio, Q, 1-4 y Esc.
- Los botones nuevos (*Esquiva* y *Cambio de arma*) se mueven y escalan en el editor de HUD.
- Los botones de pociones ya estaban (tocar un hueco del cinturón); ahora también van con el mando y el teclado.
- Simplificación honesta: el Gunmancer no tiene animación de rodar en las hojas exportadas; la esquiva usa la de andar con estela.
- Nueva prueba `_test/controles.gd`.

## 0.10.3 — Reto, progresión por orden e icono
**Llega como capa** desde **Opciones → Actualizador**. Hay que reiniciar (trae código).

- **Icono y logo de Wizard with a Gun**:
  - el menú principal enseña el logo, con «Survivor» al lado;
  - el icono de la app (y el adaptativo de Android) pasa a ser el logo. **El icono del lanzador solo cambia con una APK nueva**: queda listo para la próxima.
- **Los jefes aguantan** (de MagicCraft 2.1.4):
  - pierden como mucho su vida en unos 30 s (+15 % por cada ★ extra), con una reserva de 3 s para los golpes fuertes;
  - el daño que pasa del tope cuenta al 10 %;
  - con el bot, Bill y la Mecantadora duraban 15 s; ahora, de 23 a 80 s.
- **Más reto** (de MagicCraft 2.1.5), medido con el bot en ★:
  - enemigos con +44 % de vida y +40 % de daño, y la vida sube más rápido con los minutos (+10 % por minuto en vez de +8 %);
  - el bot antes ganaba siempre casi sin daño; ahora gana unas 3 de cada 5 y a veces cae.
- **Economía**:
  - las monedas salen el 30 % de las veces (antes 35 %) y valen un 60 % (los decimales se acumulan, no se pierden);
  - los corazones caen menos (0,8 % en vez de 1,2 %);
  - los jefes sueltan lo mismo;
  - todo está en `balance.json` → `economia` y `jefes`.
- **Progresión por orden** (de MagicCraft 2.1.11):
  - cada región se abre al ganar la anterior, con cualquier dificultad;
  - en cada región solo empieza abierta ★, y cada dificultad se abre al ganar la anterior allí;
  - lo cerrado sale en gris con lo que tienes que ganar;
  - al ganar, la pantalla final dice qué se abrió;
  - la ventana de región ahora se elige y luego se pulsa **¡A jugar!**.
- **Tu guardado no pierde nada**: si ya tenías victorias, la última región que jugabas y las anteriores cuentan como ganadas (la última, en la dificultad que tenías elegida).
- **Modo libre** en Opciones → Mod Plus → Pruebas: abre todas las regiones y dificultades.
- Arreglado: la pantalla de victoria decía siempre «Derrotaste a Isa Gladwell»; ahora nombra al jefe final de la región.
- Nueva prueba `_test/progresion.gd` (bloqueos, guardados viejos, modo libre, aguante de jefes y oro). El bot y el simulador aceptan `dif=N`.

## 0.10.2 — Efectos del original y auditoría de visibilidad
**Llega como capa** desde **Opciones → Actualizador** (sobre la base 0.10.1). Hay que reiniciar (trae código).

- **Partículas originales** en disparos, impactos y proyectiles:
  - 173 efectos de 30 familias de bala (Daño, Fuego, Escarcha, Veneno, Chispa, Rayo, Fuerza, Aceite, Vida, Orden, Invocaciones...), con sus 5 niveles cuando el original los tiene;
  - sacados de los ParticleSystem del cliente y pre-renderizados a hojas de fotogramas (`tools/vfx`): en el móvil son sprites, no simulación;
  - los efectos aditivos (brillos, rayos) se pintan con mezcla aditiva, como en el original.
- **Opciones → Mod Plus**:
  - *Estilo de los efectos*: **Original** (las partículas del juego) o **Remaster** (el dibujo del port, más ligero);
  - *Calidad de partículas*: Alta, Media, Baja (más FPS) o Sin partículas.
- **Auditoría de visibilidad** (`_test/visibilidad.gd`, va en cada versión):
  - revisa cada fotograma de los 53 enemigos y jefes, los 304 sprites de objetos del mapa, los efectos e iconos;
  - en las 4 regiones comprueba que cada evento (recompensa, fragmento, falla, altar) tiene algo visible y que cada enemigo aparece con su sprite.
- **Arreglos que encontró la auditoría**:
  - el **devorador** se volvía invisible 3/4 del tiempo al andar; el **ácaro** quieto, **Phibb** huyendo y el **Testigo** en su ataque especial parpadeaban. La animación duraba menos que la hoja: se recortan los fotogramas vacíos (`tools/spine/recortar_vacios.py`, ya en el flujo de Spine);
  - el sitio de las **recompensas** se marca con el cartel de recompensas de la región (Mechantress, Orion, Kolanna, Talia), visible de lejos.
- Simplificaciones honestas:
  - los efectos son animaciones fijas (no reaccionan a viento ni colisiones como en Unity);
  - Encanto y Teletransporte no tienen impacto en el original: usan el del Remaster;
  - el disparo de Fuego IV usa el de Fuego V (el original no tiene el IV).

## 0.10.1 — Actualizaciones pequeñas (solo lo que cambia)
**Llega como parche** desde **Opciones → Actualizador** sobre la APK 0.1. No hace falta APK nueva.

- **El actualizador ya no baja el juego entero en cada versión.** Hasta ahora cada versión era un parche acumulado desde la APK: 66 MB en la 0.10, y cada vez más cerca del límite de 100 MB por archivo de GitHub. Desde esta versión se publican **capas** con solo los archivos que cambiaron, normalmente de unos KB a pocos MB.
  - Esta 0.10.1 es la **última descarga grande** (~66 MB): deja instalada la base. Las siguientes ya son capas.
  - Si te saltas varias versiones, bajas solo las capas que te faltan, una tras otra.
- **Sin reiniciar cuando se puede**: si la actualización solo trae datos, texturas o sonidos (ajustes de balance, imágenes...), se aplica en el momento y vuelves al menú con la versión nueva.
- **Si trae código hay que reiniciar**: en Android el juego se cierra y lo vuelves a abrir tú.
- **Seguridad**:
  - cada capa se comprueba con SHA-256 antes de instalarla;
  - si una capa no deja arrancar el juego dos veces seguidas, se quita sola y vuelves a la versión anterior.
- Opciones → Actualizador y el aviso del menú dicen cuánto vas a bajar; la versión instalada muestra cuántas capas llevas.
- Es el mismo sistema de MagicCraft Survivors 2.1.13 (`capas.gd`, `hacer_capa.py`, `pck.py`). El cargador de capas va dentro del parche, así que la APK 0.1 sigue sirviendo.

### Roadmap reorganizado
- Las versiones pendientes se parten en **etapas más cortas**, ordenadas **por urgencia**:
  - 0.10.2: efectos y visibilidad;
  - 0.10.3: reto y progresión por orden;
  - 0.11: controles;
  - 0.12: automatización;
  - 0.13: guardado;
  - 0.14 y 0.15: la Torre I y II;
  - 0.16: recompensas y desafíos;
  - 0.17: el Caos;
  - 0.18 y 0.19: jefes I y II;
  - 0.20 y 0.21: NPC e historia I y II;
  - 0.22: libros;
  - 0.23: contenido restante;
  - 0.24: Sin Fin.
- No se pierde nada del plan; solo cambia el orden y el tamaño de cada paso. `tools/roadmap/plan.json` sigue el mismo orden.

### Pruebas
- **`_test/capas.sh` (nueva)**: en un clon temporal hace la base 0.10.1, una capa de datos (0.10.2, 5 KB) y una de código (0.10.3, 4 KB). Luego comprueba en el juego que:
  - con la base instalada solo baja 9,8 KB;
  - al reiniciar carga las dos capas, con el dato y el código nuevos;
  - la capa de datos se aplica sin reiniciar;
  - un juego en la 0.10 ve la base como un parche normal.
- Todo `_test/todas.sh` pasa. El bot de 36 minutos gana en el Imperium. Prueba de estrés: 3,6 ms por cuadro.

### Compatibilidad
- Funciona sobre la APK 0.1 y con guardados y perfiles de HUD de antes.
- Si estás en la 0.9 o antes, bajas directamente la 0.10.1 (trae todo lo de la 0.10).

## 0.10 — Audio original, HUD por piezas y menús para el móvil
**Llega como parche** desde **Opciones → Actualizador** sobre la APK 0.1. La [APK](https://github.com/moportor6-art/WizardsAndGuns-Survivor/tree/builds/apk) sigue siendo la misma.

### Arreglos (lo que se veía mal en el móvil)
- **El cronómetro ya cae dentro del reloj del Caos**. Antes el marco se estiraba sin mantener su proporción (420 × 135) y los números quedaban fuera, debajo de la ventana.
  - Ahora el marco conserva su forma.
  - Los números se ajustan solos a la ventana, a la izquierda de la calavera.
  - La ventana se va llenando de rojo hacia la calavera según avanza la partida, como el reloj del Caos del original.
- Pie del menú, título de la subida de nivel y avisos de la partida: en vertical se salían de la pantalla; ahora bajan de línea.
- La pestaña **Partida** de Opciones no salía (fallo desde la 0.5: devolvía su caja interior, que ya tenía padre).

### Funcionalidades
- **Editor de HUD por piezas** (como MagicCraft 2.1.2):
  - cada parte se mueve y escala por separado: vida (corazón), nivel y experiencia, vida en texto, reloj, cronómetro, bajas, oro, pausa, tambor, pociones, minimapa y barra de jefe;
  - las piezas nuevas van **pegadas a su grupo** (el cronómetro al reloj, el nivel a la vida, el oro a las bajas), así que encajan en cualquier pantalla. Al arrastrar una se suelta y queda libre;
  - **flechas** para mover de 2 en 2 píxeles, **Centrar** (en la pantalla o en su grupo), **imán** a guías (centro de pantalla y centros de las otras piezas, con línea de guía), **Pegar al grupo** y **Restablecer**;
  - los perfiles guardados de antes se migran solos.
- **Audio original "tal cual"** de los 19 bancos FMOD del cliente (unas 8.000 muestras extraídas, 280 convertidas):
  - **música de cada región**, de 3 a 4 temas del original que se van alternando:
    - Imperium: The Way of the Gear, It's Your Turn Now Kid, Overgrowth, Of Wands and Wanderers;
    - El Páramo: Ballad of the Bog, Cauldron of Moss and Bone, What's Buried Should Stay;
    - Los Yermos: Frozen Age, Snowdrifter, Heavytread, The Snow and the Silence (versiones frías);
    - El mar Árido: Tidebreaker, The Ghost of Salt and Spray, And Vultures Yet Circle;
  - **música de jefe por región** y la del **golpe al fragmento** mientras peleas en un campamento del culto;
  - **Inheritor**, el tema de la pantalla de título, en el menú;
  - **ambiente de cada región** (bosque, pantano, viento helado, viento del desierto) y el del Vacío mientras una falla del Caos está abierta;
  - **disparo según el tipo de arma y el elemento**: pistola, trabuco, carabina, varitralladora, varita cañón y ametralladora, cada una en base, fuego, hielo, veneno, chispa, fuerza y aceite. Cada tipo de arma tiene su **recarga**;
  - **voz de cada enemigo** del original (alerta al aparecer élites y jefes, ataque y muerte) para los enemigos de las 4 regiones, el Caos y los cultos;
  - **eventos**: la falla se abre y se rompe, el aviso de recompensa, la emboscada y la apertura de cofres.
- **Menús para el móvil** (como MagicCraft 2.1.4, 2.1.6 y 2.1.9):
  - las **listas se arrastran con el dedo** aunque empiece encima de un botón, con inercia, y soltar no pulsa el botón. Está en investigación, tienda, opciones, editor del tambor y pausa, y usa el mismo código que en MagicCraft;
  - pestaña **Mod Plus** en Opciones con lo que añade el port y no está en el original: minimapa, FPS, vibración y explicaciones del editor de HUD, la dificultad y el tambor.
- Roadmap: las correcciones 2.1.x de MagicCraft Survivors entran en su versión de este port (sección «Tomado de MagicCraft Survivors 2.1.x»).

### Herramientas nuevas
- `tools/audio_10.py`: elige y convierte del cliente la música, los ambientes, los disparos y recargas, las voces y los eventos, y escribe `data/sonidos.json`.
  - La música va a 56 kbps (32 kHz) para que el parche no pese de más.
  - Los temas que ya estaban de la 0.1 se reutilizan.
- `scripts/ui/arrastre.gd`: traído de MagicCraft Survivors.

### Pruebas
- **`_test/menus_movil.gd` (nueva, como en MagicCraft)**: en **720 × 1560 (vertical), 1560 × 720 y 1280 × 720** revisa el menú, la ventana de región, cada pestaña de Opciones, el HUD, la mejora, la pausa, la tienda, el editor del tambor y el editor de HUD. Comprueba que nada se sale y que el cronómetro cae dentro del reloj.
  - Encontró y arregló 4 cosas que se salían en vertical.
- **`_test/audio.gd` (nueva)**: 274 sonidos de `sonidos.json` existen y cargan. También comprueba que cada región tiene su lista de música, su jefe y su ambiente, cada arma suena con cada elemento y tiene recarga, cada enemigo tiene muerte, y que la lista de música avanza.
- Todo `_test/todas.sh` pasa. El bot de 36 minutos gana en el Imperium. Prueba de estrés: 3,5 ms por cuadro.

### Simplificaciones (honestas)
- **Música**:
  - el original mezcla capas por parámetros de FMOD (noche, combate, Caos). Aquí suena el tema base; las capas de combate, Caos y noche no entran;
  - las músicas de jefe por región son elección del port (Bedlam's Last Breath, Blizzard of Woe, Eye for an Eye), porque el banco no dice qué tema va con cada uno de estos jefes;
  - en el Imperium se mantiene Take Your Shot.
- **Voces de enemigos**: los nombres de muestra del banco no dicen a qué evento pertenecen, así que la voz de cada enemigo se eligió por su nombre: Cousin, Swuncle, Angler, Fiddler Crab, Mite, Slug, Witness...
  - Los pistoleros de los cultos usan el disparo de su arma.
  - Los saqueadores del Páramo y del mar usan voces de saqueador del cliente.
- **Calidad**: música a 56 kbps (32 kHz). El parche crece unos 28 MB por la música y los ambientes.
- Las **partículas originales** (que el roadmap ponía en la 0.10) pasan a la **0.10.1**.

### Compatibilidad
- Parche sobre la APK 0.1: no cambia el motor, `project.godot` ni el actualizador.
- Los perfiles de HUD de antes se migran a las piezas nuevas. Si el reloj o el cronómetro quedaron raros, «Restablecer» en el editor los devuelve a su sitio.

## 0.9 — Mapas originales
**Llega como parche** desde **Opciones → Actualizador** sobre la APK 0.1. La [APK](https://github.com/moportor6-art/WizardsAndGuns-Survivor/tree/builds/apk) sigue siendo la misma.

### Funcionalidades
- **Mapa de cada región generado como el worldgen del cliente** (`worldgen_assets_all`):
  - los biomas de la región (13 del Imperium, 9 del Páramo, 11 de los Yermos y 8 del mar Árido) se reparten en anillos: inicio, tier 1, 2 y 3 hacia fuera;
  - el suelo de cada bioma sale de ruido Perlin con su escala y sus umbrales de tiles, los del cliente;
  - se colocan las **estructuras hechas a mano** del original, con sus tiles y sus objetos: ruinas, cementerios, granjas, cabañas del Páramo, lagos, arrecifes, barcos hundidos, campamentos...
  - el mapa cambia en cada partida.
- **Suelo del original**:
  - 20 texturas del cliente (hierba, tierra, adoquín, musgo, barro, lodo, arena, sal, nieve, roca fría, hielo, agua...);
  - entre terrenos, los **bordes entintados** con las formas `ground-shape-*` del juego;
  - el agua y el lodo se mueven;
  - tiles con altura de cámara del original (32 × 20,6 px).
- **207 objetos del mundo**: rocas, robles, helechos, kolbaras, magnolias, setas gigantes, corales, hoodoos, mástiles, barcos, muros, estatuas, lápidas, barriles, cajas, cofres, depósitos...
  - Son las **mallas 3D del cliente pre-renderizadas** con la cámara del juego (40°, como Spine en la 0.8), con sus variantes.
  - Llevan sombra suave.
  - **Los sólidos bloquean** al jugador y a los enemigos, con la colisión del original.
- **Terreno con efecto**: el agua profunda frena a ×0,4 (jugador y enemigos) y los caminos de adoquín aceleran a ×1,2, con los valores del cliente.
- **Eventos del mapa**:
  - **Cartel de recompensas**: al acercarte aparece el objetivo del cartel (el bicho del original de esa recompensa) como élite con 2 modificadores. Al vencerlo: cofre de hierro, oro y arcana.
  - **Campamento del culto**: sus pistoleros lo defienden. Al vaciarlo te llevas un **fragmento de mundo** (cofre, oro y arcana).
  - **Falla del Caos**: se abre al acercarte y salen enemigos del Caos durante 25 s. Si la aguantas: arcana, oro y experiencia.
  - **Altar de mapa**: el minimapa enseña los eventos de alrededor.
  - **Emboscada**: te rodean enemigos de la región; al vencerlos sale un cofre.
  - **Depósitos de recursos** (sal, cobalto, hierro, pilas de mecana, helechos): quédate encima para recoger oro.
  - **Cofres del mapa**.
  - Cada tipo de evento empieza a activarse a partir de un minuto: recompensas desde el 3, emboscadas desde el 4, campamentos desde el 6 y fallas desde el 7.
- **Minimapa** (bloque nuevo del editor de HUD) con:
  - los colores de minimapa de cada tile del cliente;
  - los **iconos de mapa del original** (recompensa, fragmento, falla, altar, cofres, recursos);
  - enemigos y élites;
  - el **jefe**, pegado al borde si está lejos.
- **Flechas de borde** hacia el jefe y los eventos activos.
- **Dificultad ★ a ★★★★★** en la ventana de región:
  - la vida de los enemigos va de ×1 a ×3 y su daño de ×1 a ×2,1;
  - el premio (oro de eventos y arcana de la partida) va de ×1 a ×2,7.
  - Se recuerda la última elegida.
- La arcana de la partida suma la de los eventos.
- Opciones nuevas: **Minimapa** y **Bordes entintados del suelo** (desactivarlos aligera móviles modestos). *Decorado del mapa* ahora quita árboles, rocas y ruinas; los eventos, cofres y recursos siguen.

### Herramientas nuevas
- `tools/props/render_props.gd`: pre-render en Godot de objetos 3D del cliente a sprites.
  - Usa cámara ortográfica a 40° y el material del shader `Unlit/TintedUnlitShader`: textura × tinte, sin luz.
  - Guarda las anclas del suelo de cada sprite.
- Exportador de mallas (en `/home/claude/wagtools`, fuera del repo, como el de Spine).
  - Recorre cada prefab `WorldObject` y sus `variations` y exporta las mallas activas con su transformación.
  - A las SkinnedMesh (árboles con rig) les aplica el *skinning* en reposo: huesos × bindposes × pesos.
- `tools/datos_09.py` escribe `data/mapas.json`: materiales, biomas, objetos, 258 estructuras y eventos.
  - Cada enemigo de las estructuras queda enlazado con el suyo del port.
- `tools/assets_09.py`: 296 sprites de objetos cuantizados a 256 colores con alfa, texturas de suelo y formas de borde (12 MB).
- `tools/auditoria/tiles09.py`: velocidad y color de minimapa de cada tile (`ECSSlowEntitiesOnTileBehaviour`, `ECSTileMapPresentationComponent`).

### Pruebas
- **`_test/mapas.gd` (nueva)**:
  - datos: materiales, sprites, estructuras válidas, biomas por tier y eventos en las 4 regiones;
  - generación determinista; la ventana que calcula el hilo coincide con el cálculo directo; variedad de suelos y biomas;
  - trozos con objetos, obstáculos que empujan y recorrido del mapa cargando y descargando;
  - **cada evento** (recompensa, campamento, falla, emboscada, recurso, cofre y altar) se activa y da su premio, en las 4 regiones;
  - la dificultad multiplica vida y daño.
- Todo `_test/todas.sh` pasa. El bot de 36 minutos gana en el Imperium. Prueba de estrés: 3,2 ms por cuadro con el mapa cargado.
- **Simulador de balance** (`simulador.gd`, sin inmortalidad, 2 partidas por región, con el mapa nuevo): **8 victorias de 8, ninguna muerte**.
  - Imperium, nivel medio 104: Madre de los aojatos 33 s, Bill 42 s, La Mecantadora 58 s.
  - El Páramo, nivel medio 86: Mamá phibb 64 s, Molybdos 86 s, el Primo 60 s.
  - Los Yermos gélidos, nivel medio 104: Zyra 86 s, General Magna 30 s, Colmillolargo 44 s.
  - El mar Árido, nivel medio 108: Rey pirata 71 s, Reina rape 152 s. El Cazamagos de élite tardó 24 s en una partida y 12 min en otra: el bot se atasca a veces entre obstáculos mientras el francotirador se esconde. Queda vigilado.
  - Ajuste: la primera tanda moría en el minuto 2–9 en tres regiones. Los campamentos y recompensas se activaban demasiado pronto con enemigos de tier alto. Ahora cada evento tiene un minuto de inicio, y bajan la vida de los guardias (×1,6 → ×1) y la de los objetivos de recompensa (×3,5 → ×2,5).

### Simplificaciones (honestas)
- **Mapa**: el original une islas por puentes en un mundo de 1024 × 1024; aquí cada región es un mapa abierto con los biomas en anillos.
  - Los **abismos** (`region-chasm`) no entran, porque atraparían al jugador en un survivor.
  - Tampoco entran los puentes.
- **Bordes del suelo**: el original monta las formas por tile; aquí se dibujan en un shader con los bordes ondulados por ruido. El resultado se parece, pero no es idéntico.
- **Objetos**:
  - no se rompen a tiros (en el original sí), y las balas los atraviesan;
  - las **magnolias** salen sin copa, que en el cliente va en Spine;
  - las plantas recolectables (`dropItem-rooted-*`), los esqueletos y parte de los altares son Spine y no salen;
  - los cofres del cliente se ven abiertos (es su pose de reposo);
  - las sombras del original (mallas negras) se cambian por una sombra suave.
- **Eventos**:
  - el cartel del original se acepta en la Torre; aquí el objetivo aparece al acercarte;
  - los fragmentos de mundo dan premio, no abren islas;
  - las estructuras de recompensa o campamento sin enemigo propio usan uno de las oleadas o pistoleros del culto de la región;
  - los libros de saber son decorado.
- **Música**: sigue la del Imperium en todas las regiones (llega en la 0.10).

### Compatibilidad
- Parche sobre la APK 0.1: no cambia el motor, `project.godot` ni el actualizador.
- Guardados y perfiles de HUD de versiones anteriores siguen valiendo; el minimapa toma su sitio por defecto.

## 0.8 — Enemigos de todas las regiones
**Llega como parche** desde **Opciones → Actualizador** sobre la APK 0.1. La [APK](https://github.com/moportor6-art/WizardsAndGuns-Survivor/tree/builds/apk) sigue siendo la misma.

### Funcionalidades
- **Elegir región** al pulsar *Jugar*. Cada una tiene sus enemigos, sus jefes en los minutos 10, 20 y 30, sus élites en el 15 y el 25, su suelo original y su dificultad:
  - **Imperium** (★): lo de siempre, más la Mecana, la Constructora de la archimaga, el Culto del Hierro y el Caos;
  - **El Páramo** (★★): phibbs ladrones, rranas, tíos, milicianos, anarquistas, mecanas corruptas, saqueadores del pantano y Jeremy Edward. Jefes: Mamá phibb, Molybdos el Demente y el **Primo del Páramo**;
  - **Los Yermos gélidos** (★★★): cachorros y vulfs en manada, vulfs reales, exploradores, granaderos y guardias bárbaros, autómatas de guerra y saqueadores de la nieve. Jefes: Zyra, General Magna y **Colmillolargo**;
  - **El mar Árido** (★★★★): cangrejos ermitaños, violinistas y de obsidiana, rapes, cazamagos, cañones piratas y percebes saqueadores. Jefes: el Rey pirata, el Cazamagos de élite y la **Reina rape**.
- **Los 63 enemigos de la wiki del original**, con su esqueleto Spine pre-renderizado, su vida del cliente y su nombre en español:
  - 15 del Imperium, 13 del Páramo, 15 de los Yermos y 12 del mar Árido;
  - los **4 cultos pistoleros** (Hierro, Plomo, Cobalto y Acero, uno por región), con pistola, rifle, trabuco o varitralladora, y su bombardero;
  - **5 del Caos** en todas las regiones desde el minuto 12: ácaros que explotan, ojos y testigos con rayos, devoradores que invocan ácaros y emisarios.
- **IA nueva**:
  - salto y mordisco (vulfs, rapes);
  - **aliento** en cono de hielo o fuego (violinistas, vulf real, Colmillolargo, que además salta);
  - **francotirador** con línea de aviso (rifles, cazamagos);
  - **escondidos** que apenas reciben daño hasta que te acercas (cangrejo ermitaño en su concha, cazamagos, el Primo enterrado);
  - **ladrón**: el phibb te roba oro y huye; si lo matas, suelta lo robado y la mitad más;
  - kamikaze del Caos;
  - **rayo** con aviso;
  - **invocadores** (Mamá phibb, Reina rape, Devorador del Caos);
  - **manadas** de vulfs;
  - trabucos con abanico y ráfagas de varitralladora.
- **Ataques con elemento** y **estados en el jugador**:
  - fuego (quemadura), frío (te ralentiza), congelación (te para un momento), veneno (pilas), electricidad (arco extra), fuerza (empujón) y Caos;
  - bombas que dejan charcos del elemento y avisos en el suelo.
- **Los modificadores de élite del original** (`mod-table-generic-phase1`): fuerte, robusto, veloz, inmune, regenerador, ígneo, gélido, venenoso, eléctrico, morteros de fuego, hielo, veneno, electricidad y fuerza, onda de fuerza, gravedad, anillo de proyectiles y vida doble.
  - Los élites ígneos, gélidos, venenosos y eléctricos son inmunes a su estado, resisten su elemento (×1/3) y dejan un rastro que hace daño.
  - Aparecen al azar desde el minuto 5 y en los minutos 15 y 25. Llevan un aura del color de su modificador y sueltan un cofre de hierro.
- **Ya funcionan las resistencias e inmunidades** del equipo (0.6): 11 encantamientos más y la poción de resistencia al veneno. Ahora hay 35 encantamientos y 11 pociones usables.

### Herramientas nuevas
- `tools/datos_08.py`: los enemigos nuevos (vida del prefab y daño del ataque del cliente), las 4 regiones con sus oleadas y jefes, y los 18 modificadores.
- `tools/spine/lote_08.sh`: pre-render de 45 esqueletos y pieles. `render.mjs` gana `MAXDIM`, para recortar el cuadro en animaciones con efectos muy grandes.
- `tools/assets_08.py`: copia los sprites cuantizados a 256 colores con alfa (se ven igual y pesan unas 4,6 veces menos) y los suelos de las regiones.
- `tools/auditoria/tex_nombre.py`: exporta del cliente texturas o sprites por nombre.
- Los bots (`bot.gd`, `simulador.gd`, `captura.gd`) aceptan `region=fell | wastes | barrenSea`.

### Pruebas
- **`_test/enemigos.gd` (nueva)**:
  - los 76 tipos (63 de la wiki, más los cultos por arma y el Caos) con sprite, vida, daño y nombre;
  - cada uno aparece en su región y **ataca al jugador antes de 8 s**;
  - los 18 modificadores hacen lo suyo (vida, resistencia, rastro, mortero, anillo, regeneración);
  - estados del jugador, inmunidades y resistencias del equipo;
  - el phibb roba y devuelve oro; el ermitaño escondido apenas recibe daño; la Mamá phibb invoca.
- Todo `_test/todas.sh` pasa. El bot de 36 minutos gana en el Imperium. Prueba de estrés: 3,25 ms por cuadro.
- **Simulador de balance** (`simulador.gd`, sin inmortalidad), con los valores finales: **10 victorias de 10, ninguna muerte**.
  - Imperium, 2 partidas, nivel medio 106: Madre de los aojatos 18 s, Bill 75 s, La Mecantadora 39 s.
  - El Páramo, 2 partidas, nivel medio 92: Mamá phibb 12 s, Molybdos 60 s, el Primo 137 s.
  - Los Yermos gélidos, 4 partidas, niveles 103 y 116: Zyra 45–91 s, General Magna 22 s, Colmillolargo 16–29 s.
  - El mar Árido, 2 partidas, nivel medio 106: Rey pirata 87 s, Cazamagos de élite 45 s, Reina rape 61 s.
  - Ajustes:
    - el Páramo moría en el minuto 3–5 (balas de rrana y veneno);
    - en los Yermos, Colmillolargo no caía antes del minuto 36 (vida ×1,4 → ×1,0, Zyra ×0,45 → ×0,35);
    - el mar Árido tenía jefes de más de 3 minutos.
- Capturas de las 3 regiones nuevas.

### Simplificaciones (honestas)
- **Mapas**: las regiones usan el suelo original de cada una (hierba, nieve y arena), pero **todavía no sus decorados ni sus biomas**. El decorado del Imperium solo sale en el Imperium. Los mapas completos llegan en la 0.9.
- **Música**: todas las regiones usan la del Imperium hasta la 0.10 (audio original).
- **Daño cuerpo a cuerpo**: no está en los prefabs del cliente (va en las líneas de tiempo de la IA). Se calcula por el nivel del enemigo (T01–T20) con la regla de la 0.1. El daño a distancia sí es el del cliente.
- **Cultos pistoleros**: en el original son el muñeco del mago con piezas de su culto. Aquí son el mago del original teñido del color de su metal. El muñeco por piezas llega en la 1.2. El bombardero usa la vida del pistolero.
- **Animaciones**: 5 animaciones del cliente agotan la memoria del pre-render y se sustituyen:
  - la invocación de la Reina rape usa su rayo;
  - Colmillolargo usa el mordisco y la muerte del vulf normal;
  - los granaderos bárbaros no tienen animación de muerte y se desvanecen.
- **Jeremy Edward** usa provisionalmente la forma de monstruo de la Abuela del Páramo, porque el cliente no trae un esqueleto propio con ese nombre.
- **Caos**: ácaro, ojo, devorador, emisario y testigo. El Acólito, el Heraldo y las grietas llegan con el Caos y los jefes (0.14–0.15).
- **Regiones y dificultad**: la vida y el daño de cada región se ajustan (`mult_vida` y `mult_dano`) para que se puedan jugar desde el minuto 0. En el original se llega más fuerte a las regiones avanzadas.
- **Modificadores**: muro de hielo y mortero de francotirador no entran. Los nombres de los modificadores son del port; el cliente no los trae en español.

### Compatibilidad
- Parche sobre la APK 0.1: no cambia el motor, `project.godot` ni el actualizador.
- Guardados, perfiles de HUD e investigación de versiones anteriores siguen valiendo. La última región elegida se recuerda.

## 0.6 + 0.7 — Objetos del original e interfaz original
**Llega como parche** desde **Opciones → Actualizador** sobre la APK 0.1. La [APK](https://github.com/moportor6-art/WizardsAndGuns-Survivor/tree/builds/apk) sigue siendo la misma. Las dos versiones salen juntas.

### 0.6: objetos
- **Las 18 pociones del original**, con sus números del cliente:
  - curativas I–IV: curan 300/500/700/900 y regeneran 10/25/40/50 cada 0,5 s durante 12 s;
  - té agrio (regenera 30 s), las 3 tazas de té (velocidad +15/30/45 % durante 125 s) y el zumo relámpago (+50 % durante 12,5 s);
  - estallido de agua: moja a los enemigos de alrededor y encadena con las reacciones de la 0.4.
- **Cinturón de pociones** en el HUD, con 4 huecos, la pila del original y la recarga entre tragos. Se toca un hueco para beber.
- **Los 43 encantamientos del original**, en las 6 ranuras de equipo del original (sombrero, túnica, guantes, botas, amuleto y mochila). Cada uno va solo en sus ranuras válidas:
  - salud máxima (+50 y +200 a +1.000), regeneración I–IV;
  - daño de fuego, frío, electricidad, veneno, fuerza y orden (+10 %);
  - cadencia −20 %, recarga −20 %, retroceso −50 % (menos dispersión), velocidad +5 % y mochila más grande (+3 a +12 huecos).
- Si la ranura está ocupada, el nuevo **reemplaza al más flojo** y lo avisa. La pausa muestra el equipo.
- **Cofres**: los de madera aparecen cada 110 s cerca de ti; los de hierro, a veces o al matar una élite; los de piedra, al matar un jefe.
  - Madera: una poción y oro.
  - Hierro: eliges 1 de 3 encantamientos.
  - Piedra: eliges 1 de 3 encantamientos, más una poción fuerte y 100 de oro.
- **Tienda del Armero**: el **Joven Joshua**, el armero del original, monta su forja en los minutos 5, 15 y 25 durante 75 s.
  - Se abre al tocar su forja. Saluda y se despide con sus diálogos originales en español.
  - Vende pociones, encantamientos y mejoras de armas, balas, pólvoras e investigación. Los precios suben con los minutos.
  - **Vender**: pociones, encantamientos y lo que haya en la mochila, al 40 %. Lo vendido pasa a **Recompra**.
- **Flechas en el borde de la pantalla** hacia los cofres y la forja, con los iconos de mapa del original.
- Los 10 encantamientos que salían al subir de nivel desde la 0.1 siguen igual y se suman al equipo.

### 0.7: interfaz original
- **Fuente del HUD original**: Londrina Solid (licencia OFL, incluida en `assets/fuentes`), en todo el juego.
- **HUD con el arte del cliente**:
  - la figura encapuchada y el **corazón** que se llena con la vida: verde con regeneración, amarillo con poca vida y aviso que late;
  - nivel y experiencia en la barra de NPC del original;
  - el **reloj del Caos** del original con el tiempo de la partida;
  - la **barra de jefe** con calavera;
  - el tambor con los huecos y el anillo naranja del original, y la barra de recarga;
  - el cinturón de pociones;
  - iconos de los efectos activos con sus segundos;
  - la **viñeta roja** de poca vida del original;
  - botón de pausa cuadrado.
- **Ventanas y botones**: la pausa, la pantalla final y la tienda usan el marco negro con esquinas doradas, los separadores con filigrana y el botón naranja de confirmar del original.
  - Las cartas de mejora y de cofre usan el marco de las descripciones del original.
  - Los botones, pestañas, casillas y barras siguen la paleta del original.
- **Investigación**: los nodos usan las cajas del árbol original (completo, a medias, abierto y cerrado).
- **Editor de HUD**: bloque nuevo *Pociones*. Los demás bloques y tus perfiles guardados se conservan; el reloj y el corazón ocupan un poco más.

### Herramientas nuevas
- `tools/datos_06.py`: genera `data/objetos.json` con pociones, encantamientos, ranuras y efectos del cliente, y los diálogos del Armero.
- `tools/assets_06.py`: iconos de objetos (60), 76 piezas de interfaz reducidas para el móvil con sus bordes 9-slice (`assets/ui/ui.json`) y la fuente.
- `tools/auditoria/ui_ext.py`: exporta del cliente los 275 sprites de interfaz con sus bordes.
- `_test/bot_comun.gd`: los tres bots comparten decisiones. Beben con poca vida, eligen encantamientos, compran en la tienda y se acercan a los cofres.

### Pruebas
- **`_test/objetos.gd` (nueva)**:
  - datos de las 18 pociones y los 43 encantamientos, con icono;
  - cada poción usable hace su efecto, respeta la recarga y se acaba;
  - pila y cinturón lleno;
  - cada encantamiento usable se equipa en su ranura, cambia su número y se quita; reemplazo en ranura ocupada;
  - cofres de madera y hierro, cofre de élite;
  - Armero: llegar, comprar (cobra), vender, recomprar;
  - interfaz: tienda con sus 3 pestañas, pausa con equipo, barra de jefe y editor de HUD con el bloque de pociones.
- Todo `_test/todas.sh` pasa. El bot de 36 minutos gana. Prueba de estrés: 2,33 ms por cuadro.
- **Simulador de balance**, 3 partidas de 36 minutos: **3 victorias**, nivel medio 67. En la 0.5 eran 2 victorias.
  - Duración media de los jefes: Madre de los aojatos 36 s, Bill 81 s y La Mecantadora 139 s.
- Capturas del HUD en horizontal y en vertical, de la tienda en las dos orientaciones, del cofre, de la pausa, del menú y de la investigación.

### Simplificaciones (honestas)
- **Efectos que aún no tienen sistema** (se ven en los datos, pero no salen en cofres ni en la tienda):
  - pociones de frío y calor: llegan con los climas de las regiones (0.9);
  - sifones de caos y bomba del caos: llegan con el Caos (0.14);
  - puerta temporal: llega con la Torre (0.11);
  - resistencias e inmunidades: llegan con los ataques elementales de los enemigos (0.8);
  - encantamientos de esquiva y de caminar sobre el vacío: llegan con la esquiva (0.13);
  - seguridad de mochila: llega con la Torre (0.11);
  - curación de balas de vida: llega con los aliados (0.16).
- **Antídoto y limpieza**: en el cliente no tienen nombre ni efecto terminado, así que no entran. Las 18 son las demás.
- **Pociones al instante**: se beben al tocarlas. En el original tardan de 0,5 a 2,5 s y te frenan mientras tanto.
- **Traducción propia**: *Estallido de agua* y *Sifón de caos enorme* solo vienen en inglés en el cliente.
- **El Armero**: en el cliente el Joven Joshua es un NPC de la Torre sin sprite propio. Su forja usa la mesa de carga y su icono de mapa del original.
- **Cofres**: el original tiene llaves y tablas de botín. Aquí el contenido está en `balance.json` → `objetos`.
- **Sonidos**: la tienda y los cofres usan los sonidos de interfaz que ya había. El audio original llega en la 0.10.
- **Precios**: son del port. El original no vende con oro.

### Compatibilidad
- Parche sobre la APK 0.1: no cambia el motor, `project.godot` ni el actualizador.
- El tema se aplica desde el código (autoload de Opciones), sin tocar `project.godot`.
- Los perfiles de HUD guardados siguen valiendo; el bloque de pociones se añade con su posición por defecto.

## 0.5 — Árboles de investigación del original
**Llega como parche** desde **Opciones → Actualizador** sobre la APK 0.1. La [APK](https://github.com/moportor6-art/WizardsAndGuns-Survivor/tree/builds/apk) sigue siendo la misma.

### Lo que hay en el cliente (corrige el plan)
- Los «354 nodos» del plan son **11 árboles de investigación** (`SkillTreeData`) con **174 nodos** y **305 recetas**. No hay un árbol por familia de bala:
  - Básica, Fuego de hechicero, Electricidad de hechicero, Escarcha de alquimista, Física de alquimista, Veneno de brujo, Enfermedad de brujo, Restauración de magus, Orden de magus, Abuela Bogfen (pociones) y Construcción terrestre (suelos);
  - 133 recetas **«+»**: suben una bala a su versión **+1 a +4**. En el original cada bala trae hasta 5 proyectiles, uno por nivel, con más daño o potencia;
  - 52 recetas de **balas**, 70 de **pólvoras**, 10 de **pociones**, 4 de **venenos** y 36 de **construcciones** de la Torre.
- Hay 367 recetas «skilltree» en el cliente. Las 62 que no cuelgan de ningún árbol son de pruebas o versiones viejas y no entran.
- Los 2 nodos «First Edition» (bonus de la edición especial) no traen recetas y no entran.

### Funcionalidades
- **Pantalla de Investigación** desde el menú principal:
  - una pestaña por árbol, con los nodos, sus iconos originales y las líneas de dependencia;
  - panel con el nombre y la descripción originales, el coste, las recetas del nodo y el botón *Investigar*;
  - funciona en horizontal y en vertical (el detalle va a la derecha o abajo).
- **Reglas del original**, sacadas del código (`UnlockSkillTreeChildrenCmd`):
  - un nodo se abre cuando su padre tiene investigada su **primera** receta;
  - en los nodos de bala las recetas van **en orden**: la bala y después sus «+1» a «+4».
- **Arcana**: la moneda de investigación del original. Se gana al terminar cada partida, por bajas, minutos, jefes y victoria. Sale en la pantalla final y en el menú.
  - Los costes son los del original. Las recetas que en el original solo piden recursos cuestan un mínimo de 25.
  - Una victoria de 30 minutos da entre 1.500 y 1.700. El árbol completo cuesta 42.640, unas 27 victorias. Se ajusta en `balance.json` → `investigacion`.
- **Niveles «+» de las balas**: lo investigado se aplica en todas las partidas, con los números del proyectil original de ese nivel:
  - daño (100 niveles), daño del rayo (40), potencia de encanto (20), potencia del charco de veneno (20), rotura de lo congelado (3), calma y curación;
  - el encanto dura más con más potencia, el charco de veneno dura más y la bala congeladora rompe el hielo con más daño.
- **Investigación dentro de la partida**: nueva carta al subir de nivel, *Investigación (+N)*. Sube un «+» a una bala que llevas, solo en esa partida, hasta el máximo del original. Muestra el número que cambia, por ejemplo *Daño 30 → 33*.
- **Opciones → Partida → Bloqueos de investigación del original**:
  - activado: en la subida de nivel solo salen las balas y pólvoras ya investigadas, como en el original;
  - desactivado (por defecto): sale todo, como en la 0.4. Así nadie pierde contenido con el parche.
- **Pociones, venenos y construcciones**: se investigan ya y quedan guardados. Su efecto llega con las pociones (0.6) y la Torre (0.11). Lo dice el panel.
- El progreso de investigación y la arcana van en el guardado, en *Exportar/Importar* y en *Borrar*.

### Sistemas reutilizados
- Volcado del cliente de `tools/auditoria`: typetrees, I2 en español y curvas `NumberTable`.
- Pestañas de Opciones, ventana superpuesta y estilo de tarjetas de las versiones anteriores.

### Herramientas nuevas
- `tools/datos_05.py`: genera `data/investigacion.json` y añade a `data/balas.json` el campo `mas` con los niveles «+».
- `tools/auditoria/iconos_investigacion.py`: 297 iconos originales de las recetas.

### Pruebas
- **`_test/investigacion.gd` (nueva)**:
  - datos de los 11 árboles, con nombre e icono en cada receta;
  - reglas del original y cobro de arcana;
  - investigar los 11 árboles completos sin bloqueos;
  - cada bala en cada «+» dispara e impacta;
  - **combos**: 3.384 disparos de balas «+» con pares de pólvoras al azar, con un máximo de 264 balas en pantalla con tope de 900;
  - cartas de investigación y modo con bloqueos;
  - exportar/importar;
  - la pantalla coloca los nodos de cada árbol.
- Todo `_test/todas.sh` pasa. El bot de 36 minutos gana con 2.602 de arcana. Prueba de estrés: 2,44 ms por cuadro.
- **Simulador de balance**, 3 partidas de 36 minutos: 2 victorias, nivel medio 69. Con el mismo simulador, la 0.4 da 1 victoria y nivel medio 40. Las cartas «+» hacen la partida algo más fácil; no se tocó la vida de los jefes.
  - Duración media de los jefes: Madre de los aojatos 50 s, Bill 68 s y La Mecantadora 80 s.
- Los bots (`bot.gd`, `simulador.gd`, `captura.gd`) conocen la carta nueva. Sin eso la elegían siempre y dejaban de coger recámaras y armas.
- Capturas de la pantalla de investigación en horizontal y en vertical.

### Simplificaciones (honestas)
- **Recursos**: en el original las recetas piden arcana **y** materiales (vitae, cobalto…). Aquí solo arcana, porque los materiales llegan con la Torre (0.11).
- **Arcana**: en el original sale de los enemigos y de escanear. Aquí se calcula al terminar la partida.
- **«+» en la partida**: va por familia de bala. Si subes *Bala ardiente I* a *II*, conserva los «+» ganados en esa partida.
- Las pólvoras de aliados, Caos e invocaciones (0.13–0.16) se investigan, pero aún no salen en la subida de nivel.
- **Sonido**: el original tiene sonidos propios al abrir la pantalla y al investigar. Aquí se usan los de interfaz que ya había. El audio original llega en la 0.10.

### Compatibilidad
- Parche sobre la APK 0.1: no cambia el motor, `project.godot` ni el actualizador.
- Los guardados de la 0.4 cargan sin cambios. Empiezan con 0 de arcana y los nodos iniciales del original.

## 0.3 + 0.4 — Armas completas, balas y pólvoras
**Llega como parche** desde **Opciones → Actualizador** sobre la APK 0.1. La [APK](https://github.com/moportor6-art/WizardsAndGuns-Survivor/tree/builds/apk) sigue siendo la misma.

### 0.3: armas
- **Las 5 familias de armas del original**, cada una en sus 5 niveles con nombre, icono y datos reales:
  - Pistola de chispa;
  - Trabuco: 5 perdigones en abanico, efecto x0,45, poco alcance;
  - Carabina: bala al doble de velocidad, efecto x1,75, mucho alcance, recarga lenta;
  - Varitralladora: 0,14 s entre tiros, efecto x0,3;
  - Varita cañón: el proyectil cae en el sitio y explota.
- **Especiales**, a partir del nivel 18: La Corona Roja, Esquirol, Revientacultos de Fidrow y Wallace (la escopeta de la Mecantadora).
- **Hasta 3 armas a la vez**:
  - la primera la lleva el Gunmancer en la mano y las demás flotan a su lado, apuntando a su objetivo;
  - cada una tiene su tambor, su alcance, su recarga y su objetivo.
- Un arma nueva llega cargada con una copia de tu primera bala.
- **Mejoras al subir de nivel**: arma nueva, arma mejor, recámara extra de un arma concreta, bala nueva, mejorar bala, pólvora nueva, mejorar pólvora o encantamiento.
- **Editor de tambor** (se abre tocando el tambor del HUD o desde la pausa):
  - se toca una bala o una pólvora y luego otra recámara o la mochila para moverla o intercambiarla;
  - *Auto-cargar* llena las recámaras vacías;
  - debajo sale la descripción original de lo que eliges.
- **Mochila** para 12 balas o pólvoras. Lo que no cabe en el tambor va ahí.
- El HUD muestra el tambor del arma principal con las pólvoras de cada recámara; las otras armas salen en pequeño, con su recarga.

### 0.4: balas y pólvoras
- **Balas nuevas**:
  - Bala de madera;
  - Piedra rodante: un pedrusco que bloquea el paso y se desgasta;
  - Muro de hielo: bloquea y enfría;
  - Bola de metal: rueda y rebota de enemigo en enemigo;
  - remates de veneno: **delirio** (aturde según las dosis), **infecciosa** (12,5 de daño por dosis) y **aliento tóxico** (nube de veneno).
- **Pólvoras del original**: 59 familias jugables de las 89, con su nombre, icono, descripción y números. Van hasta 2 por recámara y se cargan solas en la bala que mejor les va; por ejemplo, las de arco eléctrico van en una bala de chispa.
  - Área I–V: explosión al impactar, que ralentiza la cadencia como en el original.
  - Crítico: probabilidad, daño y crítico contra aturdidos.
  - Electricidad: más arcos, más distancia y electricidad que prende.
  - Miedo (6): algofobia (+25 % de daño), iofobia, duración, toxicofobia, pensamientos tóxicos y tacofobia.
  - Veneno (5): dosis extra, dosis con miedo, veneno denso, concentrado y diluido.
  - Aceite (4): napalm, aceite goteante, brea y aceite denso.
  - Fuego que se propaga; congelación prolongada; frío más largo y más fuerte.
  - Taladro de hielo y fuerza fragmentadora.
  - Encanto: constitución, fuerza, naturaleza amable y potenciador.
  - **Búsqueda** de todo, enemigos, ardiendo, congelados, envenenados, en estasis o mojados.
  - **Estelas** de fuego, escarcha, electricidad, aceite, veneno y agua.
  - Velocidad aumentada y reducida I–III, aceleración, desaceleración, **bumerán**, serpenteo y bamboleo.
  - Traspasatodo, traspasaenemigos, transferencia cinética, inversión de fuerza, impacto contundente y telequinesis (atrae las gemas).
- **Reacciones del original**:
  - aceite + fuego: quemadura doble que salta a los aceitados de alrededor;
  - agua + frío: congela al momento;
  - el agua apaga el fuego y el fuego descongela;
  - la electricidad corre por los mojados (el doble de daño) y prende a los aceitados;
  - **romper lo congelado** con fuerza o 100 de daño, con daño de rotura y 3 esquirlas.
- Estados visibles sobre cada enemigo (fuego, veneno, frío, aceite, agua y miedo) y números de daño **crítico**.

### Pruebas
- **`_test/polvoras.gd` (nueva)**:
  - todas las armas, balas y pólvoras jugables disparan sin errores y modifican la bala;
  - área, aceite + fuego, agua + frío, romper con fuerza, rayo por el agua, búsqueda, estela, mortero, remate de veneno y las 4 invocaciones;
  - 3 armas, mochila y auto-cargar.
- Todo `_test/todas.sh` pasa: estrés en 3,3 ms por cuadro y el bot de 36 minutos gana.
- **Simulador de balance**, 3 partidas: 3 victorias, nivel medio 60. Duración media de los jefes:
  - Madre de los aojatos: 34 s (su vida bajó de x3 a x2);
  - Bill: 57 s;
  - La Mecantadora: 34 s.
- Capturas de la partida con 2 armas y del editor de tambor.

### Simplificaciones (honestas)
- **Armas extra**: el Gunmancer sigue llevando en la mano su pistola del esqueleto. Las otras armas flotan con su icono original (la animación con cada arma en la mano necesita el muñeco de piezas, en la 1.2).
- **Editor de tambor**: es de *tocar y colocar*, no de arrastrar; es más fiable en el móvil.
- **Pólvoras y balas que aún no están**: 30 de las 89 pólvoras (aliados, Caos, invocaciones, repetidas y de prueba) y la bala teletransportadora. Llegan con el Caos, los aliados y el apuntado manual.
- **Números de las pólvoras**: son los del original. Cómo se aplican es del port; por ejemplo, el área hace un 60 % del daño de la bala a los de alrededor.
- **Iconos**: dos pólvoras (serpenteo y bamboleo) no traen icono en el cliente y usan el de la pólvora aleatoria.

### Compatibilidad
- Parche sobre la APK 0.1: no cambia el motor, `project.godot` ni el actualizador.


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
