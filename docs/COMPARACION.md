# Comparación con el original (0.25)

Generada con `tools/auditoria/comparar_025.py` sobre el volcado del cliente. Cuenta ids del original contra los datos del juego.
No cuentan los ids que el original dejó sin terminar: `antidote`, `chaos-chaosMite-mini-tutorial-T01`, `cleanse`, `immunePoison-deprecated`, `mortar-base`, `necro-bigDangle-T00`, `necro-dangle-T00`, `necro-dangleHerder-T00`.

| Apartado | Original | En el juego | % | Nota |
|---|---:|---:|---:|---|
| Enemigos · gunSlinger | 16 | 16 | 100 % | por entidad del original (`-T<escalón>`) |
| Enemigos · chaos | 11 | 11 | 100 % | por entidad del original (`-T<escalón>`) |
| Enemigos · imperium | 9 | 9 | 100 % | por entidad del original (`-T<escalón>`) |
| Enemigos · wastes | 9 | 9 | 100 % | por entidad del original (`-T<escalón>`) |
| Enemigos · fell | 7 | 7 | 100 % | por entidad del original (`-T<escalón>`) |
| Enemigos · barrenSea | 7 | 7 | 100 % | por entidad del original (`-T<escalón>`) |
| Enemigos · necro | 3 | 3 | 100 % | por entidad del original (`-T<escalón>`) |
| Balas | 73 | 73 | 100 % |  |
| Pólvoras (datos) | 94 | 94 | 100 % | las que no hacen nada en un survivor (base, random, wavy, removedamage, homing-friendly) no se juegan |
| Pociones | 18 | 18 | 100 % | +4 venenos de receta |
| Encantamientos | 43 | 43 | 100 % |  |
| Armas (modelos) | 66 | 66 | 100 % | cada modelo con sus niveles; las tiradas al azar del original van en el mismo modelo |
| Equipo · hat | 62 | 0 | 0 % | plan: los *glamours* de la 1.2.1 |
| Equipo · robes | 43 | 0 | 0 % | plan: los *glamours* de la 1.2.1 |
| Equipo · masks | 39 | 0 | 0 % | plan: los *glamours* de la 1.2.1 |
| Equipo · gloves | 38 | 0 | 0 % | plan: los *glamours* de la 1.2.1 |
| Equipo · boots | 38 | 0 | 0 % | plan: los *glamours* de la 1.2.1 |
| Equipo · amulet | 31 | 0 | 0 % | plan: los *glamours* de la 1.2.1 |
| Equipo · eyes | 29 | 0 | 0 % | plan: los *glamours* de la 1.2.1 |
| Equipo · backpack | 17 | 0 | 0 % | plan: los *glamours* de la 1.2.1 |
| Música (pistas y capas) | 166 | 66 | 40 % | cuenta las capas de noche, combate y Caos; lo que queda son mezclas alternativas de esas capas (Vapor, Dark Pulses), las versiones sin frío de los Yermos, las capas del atraco y trozos de cinemática |

## Lo que falta, por apartado

**Música (pistas y capas)**: `Action strike layer`, `Ballad Chaos Dark Pulses (NPLFO)`, `Ballad NIGHT vapor`, `Ballad vapor`, `Bedlam's Last Breaeth (vocal loop)`, `CR Death Am`, `CR Death Bm`, `CR Death Dm`, `CR Death E-flatm`, `CR Death F#m`, `CR Death Fm`, `CR Escape Am`, `CR Escape Bm`, `CR Escape Dm`, `CR Escape E-flatm`, `CR Escape F#m`, `CR Escape Fm`, `Calm Before Chaos (repan)`, `Cauldron chaos dark pulses (NPLFO)`, `Chaos NIGHT Vapor`, `Chaos Vapor`, `Chaos particles loop`, `Damage Layer (stereo fix test)`, `Frozen Age`, `Frozen Age (cold) Vapor`, `Frozen Age - Night Version`, `Frozen Age - combat drums`, `Frozen Age Dark Pulses (NPLFO)`, `Frozen Age NIGHT (cold) Vapor`, `Frozen Age NIGHT Vapor`, `Frozen Age Vapor`, `Gear Action Strikes Layer (stereo fix test)`, `Gear Damage Layer`, `Ghost of Salt Dark Pulses (NPLFO)`, `Ghost of Salt Night Vapor`, `Ghost of Salt Vapor`, `Heavytread`, `Heavytread - Night Version`, `Heavytread Dark Pulses (NPLFO)`, `Heavytread NIGHT Vapor`, `Heavytread Vapor`, `Heavytread combat layer`, `Heist FADE IN layer (first)`, `Heist FADE IN layer (loop)`, `Heist FADE OUT layer (first)`, `Heist FADE OUT layer (loop)`, `Heist STATIC layer (first)`, `It's Your Turn Dark Pulses (NPLFO)`, `It's Your Turn Now Kid combat taiko layer (stereo fix test)`, `It's Your Turn Now, Kid NIGHT vapor`, `It's Your Turn Now, Kid vapor`, `Mourn What Is Lost, Mind What Remains (first part)`, `Of Wands And Wanderers Dark Pulses (NPLFO)`, `Of Wands And Wanderers Vapor`, `Of Wands And Wanderers Vapor NIGHT`, `Overgrowth NIGHT Vapor`, `Overgrowth Vapor`, `Overgrowth chaos dark pulses (NPLFO)`, `Rot and Ruin with no tail, with loop`, `Rot and Ruin with tail`, `… y 40 más`

