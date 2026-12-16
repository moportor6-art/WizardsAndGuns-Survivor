# Cambios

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
