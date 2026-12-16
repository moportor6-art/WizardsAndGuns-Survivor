# Inventario del cliente (auditoría 0.0)

Cliente: *Wizard with a Gun* (Galvanic / Devolver Digital), versión de PC (Steam).
Motor: Unity **2020.3.48f1**, scripting **Mono**.

## Código
| Ensamblado | Archivos (ILSpy) | Qué tiene |
|---|---|---|
| `WizGun.dll` | 4.140 | Juego: armas, balas, IA, jefes, Caos, recompensas, Torre, UI |
| `GGECS.dll` | 304 | ECS propio de Galvanic |
| `GGAI.dll` | 123 | IA por estados y utilidad |
| `GGWorldGen.dll` | 76 | Generación de regiones e islas |
| `Assembly-CSharp.dll` | 38 | Restos y utilidades |

Otros: `GGPhys` (física), `NetCode` (co-op en red), `spine-unity` / `spine-csharp` (Spine 4.1), `FMODUnity` (audio), `I2.Loc` (textos), `CFXRRuntime` (efectos).

## Datos (Addressables, `StreamingAssets/aa/StandaloneWindows64`)
| Bundle | Contenido principal |
|---|---|
| `recipes` | 64 balas, 30 armas, 89 pólvoras, 354 nodos de árbol de habilidad, 43 encantamientos, 18 pociones, 274 *glamours*, 220 construcciones, wiki (63 enemigos, 6 jefes, 14 aliados, 9 del Caos, 155 edificios), 58 libros, fragmentos de mundo, recetas de procesado |
| `items` | tablas de botín (`lootTable-*`), tablas de balas y pólvoras por nivel, animaciones del Gunmancer |
| `actions-and-ai` | IA (FSM y utilidad), ataques, *timelines*, efectos, **64 esqueletos Spine 4.1** (`.skel` + `.atlas`) |
| `prefabs` | entidades del juego (enemigos, proyectiles, objetos, edificios) |
| `skins` | 1.699 piezas del muñeco del mago (sombrero, túnica, ojos, guantes, botas, máscara, amuleto, mochila, armas) |
| `status-effects` | 173 efectos (encantamientos, pociones, modificadores de recompensa) |
| `worldgen` | regiones, islas, biomas y caminos de Frozen Wastes, Barren Sea, The Fell e Imperium |
| `chaos` | 17 tablas de oleadas del Caos |
| `dialogue` / `quests` | 141 diálogos, 16 misiones |
| `map` | 59 iconos del mapa |
| `tile-data`, `modifiers`, `recipe-lists` | tiles, modificadores de élite, listas de fabricación |

## Arte
- 3.700 texturas, 4.897 sprites, 209 clips de animación, miles de sistemas de partículas.
- Spine 4.1 (binario) para enemigos, jefes y NPC.

## Audio
19 bancos FMOD (982 MB): `Music`, `Bosses`, `Guns`, `Spells`, `Player`, `NPCs`, `UI`, `Ambiances`, `Environment`, `The Tower`, `Title Screen`, `Enemies - Frozen Wastes / Barren Sea / The Fell / Imperium / Chaos / Other`, `Master`.

## Textos
Localización I2 (`I2Languages`, 3,3 MB) con español, inglés, francés, alemán, italiano, portugués, ruso, japonés, coreano y chino.

## Jefes (orden de las misiones del original)
| Misión | Jefe (`BossType`) |
|---|---|
| BQ1 | Mechantress (Isa) |
| BQ2 | Orion, el Mago Desquiciado (*Stark Ravin' Magus*) |
| BQ3 | Kolanna, la Heredera que Abdicó (*Abdicant Heir*) |
| BQ4 | La Cazadora (Talia) |
| BQ5 | El jefe del Caos |
| BQ6 | El Caos verdadero |

Además: Man-o-War (jefe de la wiki), minijefes (Cazamagos, Snarl, Bill, Jynx, Phrogg, Phibb, Gallows, constructos y Mechana oscuros, Gunslingers jefe) y jefes de evento del Caos (Testigo y Ojo).
Qué jefe va en cada región se confirma en la 0.15 leyendo `worldgen` y las misiones.

## Qué no se sube al repo
Los archivos originales: `.assets`, `.resS`, `.resource`, `.bundle`, `.bank`, ejecutables, DLL y el artbook en PDF. Sí se suben los recursos ya convertidos que el juego usa.
