# Wizards and Guns Survivor

Fangame **sin fines de lucro** de *Wizard with a Gun* (Galvanic / Devolver Digital) en formato *survivor*: tus armas disparan solas las balas que cargas en el tambor, en orden, como en el original. Hecho en **Godot 4.3** para **Android**; el port a PC llega al final del desarrollo.

Sin anuncios, sin donaciones, sin ventas. Todos los derechos de *Wizard with a Gun* y su arte pertenecen a sus autores. Este repositorio no incluye los archivos del cliente original; solo el código, las herramientas y los recursos ya convertidos que el juego usa.

Plan completo en [`ROADMAP.md`](ROADMAP.md) · Inventario del cliente en [`docs/inventario.md`](docs/inventario.md) · Cambios en [`CHANGELOG.md`](CHANGELOG.md)

**Versión actual: 1.0 (estable)**: las 4 regiones del original en orden (Imperium, Ciénaga, Yermos y Mar Yermo) con la Torre entre partidas, el Caos, los Jinetes, el Heraldo, el Oculus y el Dios exiliado con sus dos finales, y el Modo Sin Fin. Comparación con el original en [`docs/COMPARACION.md`](docs/COMPARACION.md) y balance con el bot en [`docs/BALANCE.md`](docs/BALANCE.md).

**Descargar la APK**: [rama `builds` → `apk/`](https://github.com/moportor6-art/WizardsAndGuns-Survivor/tree/builds/apk). Después, las actualizaciones llegan como parche desde el propio juego.

## Estructura (desde la 0.1)
- `data/`: datos originales convertidos (armas, balas, pólvoras, enemigos) y `balance.json`.
- `scripts/`: `core/` (datos, sonido, opciones, actualizador), `juego/`, `ui/`.
- `assets/`: recursos convertidos del cliente.
- `tools/`: auditoría y extracción (UnityPy, ILSpy, Spine 4.1, FMOD).
- `_test/`: pruebas automáticas y bot.

## Actualizaciones
Desde la 0.1, el juego se actualiza solo desde **Opciones → Actualizador** con parches de la rama `builds` (igual que MagicCraft Survivors). Desde la 0.10.1 llegan como capas pequeñas sobre la base 0.10.1.
