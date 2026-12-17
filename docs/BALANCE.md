# Balance con el bot (0.25)

`_test/matriz.sh`: el bot juega cada región en las 5 dificultades (12 min, sin inmortalidad, sin progreso de la Torre) y en ★ y ★★★★★ hasta el jefe final (31 min, inmortal).
El bot es torpe a propósito: no esquiva los ataques de área avisados ni usa la esquiva. Lo que cuenta es la tendencia, no cada partida (de una a otra cambia mucho).

## Supervivencia: minuto de la muerte († ) antes y después de la revisión

| Región | ★ | ★★ | ★★★ | ★★★★ | ★★★★★ |
|---|---|---|---|---|---|
| imperium antes | vive 12:00 | 4:17 † | 5:33 † | 1:24 † | 1:39 † |
| imperium después | vive 12:00 | vive 12:00 | 4:31 † | 7:45 † | 4:57 † |
| fell antes | vive 12:00 | 6:23 † | 2:35 † | 3:00 † | 2:13 † |
| fell después | 4:29 † | vive 12:00 | 3:06 † | 4:59 † | 5:00 † |
| wastes antes | 4:42 † | 1:06 † | 2:04 † | 0:35 † | 1:26 † |
| wastes después | vive 12:00 | vive 12:00 | 3:08 † | 6:30 † | 4:42 † |
| barrenSea antes | vive 12:00 | 1:39 † | 1:46 † | 0:51 † | 1:14 † |
| barrenSea después | 9:46 † | vive 12:00 | 11:27 † | 10:25 † | 9:26 † |

Tiempo medio vivido: **235 s antes → 487 s después** (de 720).

Antes se moría en el primer minuto y medio en ★★★★ y ★★★★★ de casi todas las regiones. Las causas: las manadas de vulfs y cachorros enteras desde el minuto 0 (Yermos), el rape joven desde el minuto 0 (Mar Yermo) y la dificultad entera desde el primer segundo.

## Jefes (36 min inmortal, ★, las 4 regiones)

| Jefe | Antes | Después |
|---|---|---|
| Jefe final (Isa, Orión, Kolanna, Talia) | Orión 43 s; Isa, Kolanna y Talia sin vencer en 60 s (Isa, unos 200 s) | 26–56 s; se ganan las 4 regiones |
| Jefes de evento del Caos (Mecaguardián, Consejo de liches, Reina rape, Lanudo) | 21–1136 s | 20–114 s |
| Jefes de región (minutos 10 y 20) | 31–628 s | 37–132 s |

Las peleas largas de antes venían de que todas las armas disparaban al enemigo más cercano y no al jefe. Desde la 1.0, las armas flotantes apuntan al jefe que tengan a su alcance; la pistola sigue con el más cercano. Se apaga en Opciones.

## Qué cambió

- La vida y el daño extra de la dificultad entran poco a poco: del 30 % en el minuto 0 al 100 % en el minuto 8.
- Los jefes y élites solo reciben el 60 % de la vida extra de la dificultad.
- Los primeros 6 minutos los enemigos normales pegan menos (del 55 % al 100 %).
- Las manadas (vulfs, cachorros) crecen con los minutos: 1 animal, y uno más cada 3 minutos hasta su tamaño del original.
- Mar Yermo: el rape joven sale desde el minuto 1, en grupos aparte.
- Vida de los jefes ×2,6 (antes ×3).
- Jefes de evento del Caos ×0,6, y los primeros de la partida con la mitad (llega al 100 % en el minuto 20).
- Mecaguardián 1900 de vida (antes 3000), Reina rape 2400 (antes 3200), Liche 800 (antes 1100), Zyra ×0,25 (antes ×0,35).
- 1.0: las armas flotantes apuntan al jefe más cercano a su alcance.

