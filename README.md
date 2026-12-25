# juego_duoc

RPG 2D de ambientación estudiantil desarrollado originalmente en Godot 4.3 Standard.

## Versión del motor y actualización prevista

El proyecto original se desarrolló con **Godot 4.3**. La reconstrucción mantiene
esa versión como base de configuración y se actualizará a **Godot 4.8 Standard**,
con GDScript y el renderizador Compatibility. Las pruebas automatizadas se ejecutan
con 4.8; la migración formal de la configuración todavía está pendiente.
El usuario verificó visualmente los prototipos v0.1.0 y v0.2.0 (dos misiones completadas); v0.3.0 requiere una nueva prueba visual.

## Prototipo v0.3.0 — Inventario

- Abre la mochila con **I**. Tiene 12 espacios, navegación con flechas/clic y detalles de objetos.
- Los objetos de misión aparecen en el inventario al recogerlos y desaparecen al entregarlos.
  No se pueden descartar; si no hay espacio, el objeto permanece en el mapa y la misión no avanza.
- Los objetos comunes se acumulan hasta 9 por espacio. Hay dos lápices y una colación en el mapa
  para probar el sistema. El botón **Descartar 1** elimina una unidad del objeto común seleccionado
  (no la deja en el suelo); la colación aún no tiene efecto consumible.
- Mientras la mochila está abierta, el personaje no se mueve ni interactúa con el mapa.
  Se cierra con I o Esc; no interrumpe diálogos activos.

### NPC y misiones reutilizables

El juego contiene tres misiones independientes de búsqueda y entrega:

| NPC | Misión | Objeto |
| --- | --- | --- |
| Sofía | El cuaderno perdido | Cuaderno |
| Martín | El respaldo perdido | Pendrive |
| Valentina | Una identidad extraviada | Credencial |

Puedes activar las tres misiones al mismo tiempo. Los objetos solo aparecen cuando
se acepta su misión y desaparecen al recogerlos. El objetivo rastreado cambia al
aceptar, recoger o entregar; Tab alterna entre las misiones activas. Los diálogos
bloquean el movimiento. Los dibujos son originales y provisionales.

### Cómo jugar

1. Clona este repositorio o usa **Code → Download ZIP** y extrae el archivo.
2. En Godot 4 Standard, elige **Importar** y selecciona `project.godot`.
3. Abre el proyecto y presiona **F5**.
4. Habla con los NPC marcados con !, encuentra sus objetos y regresa con cada uno.

| Tecla | Acción |
| --- | --- |
| WASD / flechas | Moverse |
| E | Interactuar / avanzar diálogo |
| Espacio / Enter | Avanzar diálogo |
| Esc | Cerrar diálogo o inventario |
| I | Abrir/cerrar inventario |
| Flechas / clic (inventario abierto) | Seleccionar espacio |
| Tab | Cambiar misión activa rastreada |

### Crear otra misión sin modificar el código

La plantilla actual permite misiones de un objeto y un NPC que pide y recibe el objeto.

1. Duplica un archivo `.tres` de `missions/` (por ejemplo, `cuaderno.tres`).
2. Abre el recurso en el Inspector. Asigna un ID único, título, IDs del NPC y del
   objeto, nombres, objetivos y diálogos para cada estado. No dejes vacíos los
   diálogos de introducción, recordatorio, recogida o entrega.
3. Instancia `scenes/npc.tscn` dentro de `scenes/campus.tscn`. Coloca el NPC en una
   zona libre, asigna su ID y nombre correspondientes y arrastra el nuevo recurso
   al campo **Mission**. Puedes cambiar sus colores.
4. Instancia `scenes/quest_item.tscn` en otro punto accesible. Asigna el mismo recurso
   **Mission**, el ID del objeto que definiste y una apariencia (cuaderno, USB o tarjeta).
5. Guarda la escena y presiona F5. El NPC y el objeto se registran automáticamente.

Cada misión sigue el flujo: **no iniciada → búsqueda → retorno → completada**.
Los IDs y el estado impiden recoger o entregar objetos de otras misiones, o completar
la misma misión dos veces.

### Organización

- `project.godot`: configuración y autoload de GameState.
- `scenes/campus.tscn`: escenario de prueba, colisiones, instancias y HUD.
- `scenes/npc.tscn` y `scenes/quest_item.tscn`: escenas reutilizables.
- `missions/*.tres`: datos editables de cada misión.
- `scripts/mission_definition.gd`: esquema de los datos de misión.
- `scripts/game_state.gd`: registro, estado por ID, transiciones y seguimiento.
- `scripts/npc.gd` y `scripts/quest_item.gd`: interacciones de NPC y objetos.
- `scripts/player.gd`: movimiento y animación básica.
- `scripts/campus.gd`: búsqueda del interactuable más cercano y escenario.
- `scripts/hud.gd`: diálogos e indicador de objetivos.
- `scripts/inventory_model.gd`: 12 espacios, pilas, protección y transacciones.
- `scenes/inventory.tscn`, `scripts/inventory_panel.gd` y `scripts/inventory_slot.gd`: interfaz de mochila.
- `scenes/supply.tscn` y `scripts/supply.gd`: objetos comunes reutilizables.
- `tests/`: pruebas automatizadas de integración.

### Verificación

Validado con Godot 4.8 Standard en modo headless. Desde la raíz del proyecto:

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . res://tests/smoke_test.tscn
```

Resultado esperado: `RESULT: 72/72 passed`. En Windows, sustituye `godot` por la ruta
al ejecutable de Godot (preferiblemente la variante console).

### Pendiente

Equipamiento, uso de consumibles, economía y recompensas, tipos de misión adicionales, decisiones, arte definitivo, sonido,
transiciones entre escenarios y guardado/carga de partidas. El avance de las misiones y el inventario
se conservan solo durante la sesión actual.
