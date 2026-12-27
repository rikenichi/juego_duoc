# juego_duoc

RPG 2D de ambientación estudiantil desarrollado originalmente en Godot 4.3 Standard.

## Versión del motor y actualización prevista

El proyecto original se desarrolló con **Godot 4.3**. La reconstrucción mantiene
esa versión como base de configuración y se actualizará a **Godot 4.8 Standard**,
con GDScript y el renderizador Compatibility. Las pruebas automatizadas se ejecutan
con 4.8; la migración formal de la configuración todavía está pendiente.
El usuario verificó visualmente v0.1.0, v0.2.0 (dos misiones completadas) el inventario de v0.3.0 y el diario de v0.4.0. v0.5.0 recibió una comprobación visual del diario y sus recompensas; la prueba de guardado en Windows sigue pendiente. v0.6.0 requiere una nueva prueba visual.

## Prototipo v0.6.0 — Niveles y atributos

- Presiona **C** para abrir la ficha del estudiante: nivel, XP total, barra hacia el
  nivel siguiente, créditos, atributos y puntos disponibles.
- El primer ascenso ocurre a los **50 XP totales**; los siguientes umbrales son
  150, 300, 500… (el costo del próximo nivel es 50 × nivel actual).
- Cada ascenso otorga 3 puntos para distribuir entre Inteligencia, Carisma,
  Energía, Disciplina y Creatividad. Todos comienzan en 5; cada punto aumenta
  un atributo en 1. Los puntos no se pueden gastar más de una vez ni reasignar.
- Usa las flechas arriba/abajo y Enter, o los botones +1, para mejorar un atributo.
  C o Esc cierra la ficha. No puede superponerse con otros menús o diálogos.
- Las misiones actuales suman 95 XP y permiten llegar al nivel 2 con 45/100 XP
  hacia el nivel 3. Los atributos son una base de progresión: todavía no modifican
  minijuegos, diálogos, energía consumible ni otras acciones.
- El guardado JSON v2 conserva los puntos invertidos. Los archivos de guardado v1
  de v0.5.0 pueden cargarse: conservan su XP, calculan el nivel y dejan todos los
  puntos ganados sin asignar. El siguiente guardado usa v2.

### Guardado manual (v0.5.0)

- Durante la exploración, presiona **F5** o **K** para guardar y **F9** o **L** para cargar.
  K y L son alternativas cuando el editor de Godot intercepta las teclas F5/F9.
- Se guarda un único archivo local, `user://savegame.json`, con formato JSON versionado.
  Guardar otra vez reemplaza esa ranura; cargar vuelve al último guardado y descarta el
  progreso posterior que no se haya guardado.
- El archivo conserva el escenario/posición, todas las etapas de las misiones,
  la misión rastreada, los 12 espacios del inventario, objetos comunes ya recogidos,
  XP, créditos y distribución de atributos. La visibilidad de los objetos de misión se deriva de su etapa.
- Se valida el archivo completo antes de modificar la partida: versión, posición
  libre de colisiones, misiones, recompensas, inventario y objetos recogidos.
  Un archivo ausente, dañado o incompatible muestra un aviso sin modificar la sesión.
- Al guardar, se escribe primero un archivo temporal y se intenta reemplazar el archivo
  de destino sin borrarlo previamente. Se muestran avisos de éxito o error.
- El guardado y la carga se bloquean durante diálogos o menús. No hay autoguardado
  ni carga automática al iniciar. Los archivos son locales al usuario, no se suben a GitHub.
- En Windows, Godot administra `user://` en la carpeta de datos del proyecto. Desde el
  editor se puede abrir con **Proyecto → Abrir carpeta de datos de usuario**.
  Los objetos comunes nuevos deben tener un **Pickup ID** único y estable.

### Diario de misiones y recompensas (v0.4.0)

- Presiona **J** para consultar las misiones aceptadas, activas y completadas.
- Selecciona una misión con las flechas arriba/abajo o el ratón para ver el NPC,
  su descripción, el objetivo actual y la recompensa prevista o recibida.
- Enter o **Seguir misión** cambia el objetivo rastreado para las misiones activas.
- La recompensa se otorga automáticamente una sola vez al devolver el objeto
  correcto. Los puntos de experiencia (XP) y los créditos ficticios del campus
  se acumulan y se muestran en el diario. No ocupan espacio de inventario.
- Las recompensas están configuradas en los recursos de misión:
  25 XP / 10 créditos (Sofía), 40 XP / 15 créditos (Martín),
  30 XP / 12 créditos (Valentina). Total: 95 XP y 37 créditos.
- Son valores provisionales de diseño. Todavía no hay niveles ni compras,
  pero la XP ya permite subir de nivel y asignar atributos; los créditos aún no se pueden gastar.
- J o Esc cierra el diario. El movimiento y las interacciones con el mapa se
  bloquean mientras está abierto; no se superpone con el inventario ni diálogos.

### Inventario (v0.3.0)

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
| Esc | Cerrar diálogo, inventario, diario o ficha |
| C | Abrir/cerrar ficha del personaje |
| Flechas arriba/abajo y Enter (ficha abierta) | Seleccionar y mejorar atributo |
| J | Abrir/cerrar diario |
| Flechas arriba/abajo o clic (diario abierto) | Seleccionar misión |
| Enter (diario abierto) | Seguir misión activa seleccionada |
| I | Abrir/cerrar inventario |
| Flechas / clic (inventario abierto) | Seleccionar espacio |
| Tab | Cambiar misión activa rastreada |
| F5 / K (en juego) | Guardar manualmente |
| F9 / L (en juego) | Cargar último guardado |

### Crear otra misión sin modificar el código

La plantilla actual permite misiones de un objeto y un NPC que pide y recibe el objeto.

1. Duplica un archivo `.tres` de `missions/` (por ejemplo, `cuaderno.tres`).
2. Abre el recurso en el Inspector. Asigna un ID único, título, IDs del NPC y del
   objeto, nombres, objetivos, resumen, recompensas (XP y créditos) y diálogos para cada estado. No dejes vacíos los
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
- `scripts/game_state.gd`: registro, estado por ID, transiciones, seguimiento y recompensas.
- `scripts/npc.gd` y `scripts/quest_item.gd`: interacciones de NPC y objetos.
- `scripts/player.gd`: movimiento y animación básica.
- `scripts/campus.gd`: búsqueda del interactuable más cercano y escenario.
- `scripts/hud.gd`: diálogos e indicador de objetivos.
- `scripts/inventory_model.gd`: 12 espacios, pilas, protección y transacciones.
- `scenes/inventory.tscn`, `scripts/inventory_panel.gd` y `scripts/inventory_slot.gd`: interfaz de mochila.
- `scenes/supply.tscn` y `scripts/supply.gd`: objetos comunes reutilizables.
- `scenes/journal.tscn` y `scripts/journal_panel.gd`: diario, detalles y selección de misión activa.
- `scripts/character_progress.gd`: curva de XP, cálculo de nivel y puntos, atributos.
- `scenes/character.tscn` y `scripts/character_panel.gd`: ficha del personaje.
- `scripts/save_manager.gd`: captura, validación, escritura, carga y migración del archivo local.
- `tests/`: pruebas automatizadas de integración y guardado.

### Verificación

Validado con Godot 4.8 Standard en modo headless. Desde la raíz del proyecto:

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . res://tests/smoke_test.tscn
godot --headless --path . res://tests/save_test.tscn
```

Resultados esperados: `RESULT: 124/124 passed` y `SAVE RESULT: 47/47 passed`. Las pruebas de guardado usan archivos temporales independientes del guardado real. En Windows, sustituye `godot` por la ruta
al ejecutable de Godot (preferiblemente la variante console).

### Pendiente

Equipamiento, uso de consumibles, economía (tiendas y compras), efectos de los atributos, tipos de misión adicionales, decisiones, arte definitivo, sonido,
transiciones entre escenarios, autoguardado, múltiples ranuras y migraciones de archivos entre futuras versiones.
