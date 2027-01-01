# juego_duoc

**Prototipo académico en desarrollo · RPG 2D · Godot / GDScript**

Proyecto de exploración de sistemas de juego, ambientado en un campus estudiantil. Implementa misiones reutilizables, NPC, diálogos con decisiones, inventario, progresión, relaciones, desafíos académicos, economía y persistencia de partidas.

### Resumen técnico

| Componente | Implementación |
|---|---|
| Lógica del juego | GDScript, escenas y recursos reutilizables |
| Estado y persistencia | Guardado JSON, migración de partidas y validación del estado |
| Interacción | NPC, misiones, diálogos, comercio e inventario |
| Verificación | Seis suites de pruebas headless documentadas más abajo |

**Estado actual:** v0.10.0; la validación visual de esta versión y la migración formal a Godot 4.8 continúan pendientes. El historial de desarrollo y las instrucciones de ejecución se conservan a continuación.


RPG 2D de ambientación estudiantil desarrollado originalmente en Godot 4.3 Standard.

## Versión del motor y actualización prevista

El proyecto original se desarrolló con **Godot 4.3**. La reconstrucción mantiene
esa versión como base de configuración y se actualizará a **Godot 4.8 Standard**,
con GDScript y el renderizador Compatibility. Las pruebas automatizadas se ejecutan
con 4.8; la migración formal de la configuración todavía está pendiente.
El usuario verificó visualmente v0.1.0, v0.2.0 (dos misiones completadas) el inventario de v0.3.0 y el diario de v0.4.0. v0.5.0 recibió una comprobación visual del diario y sus recompensas; la prueba de guardado en Windows sigue pendiente. v0.6.0 fue verificada visualmente por el usuario; v0.7.0 fue verificada visualmente por el usuario; v0.8.0 fue verificada visualmente; v0.9.0 fue verificada visualmente; v0.10.0 queda pendiente de prueba visual en Windows.

## Prototipo v0.10.0 — Cafetería y economía

Visita el puesto de Camila en la parte inferior del patio central y presiona
**E**. La tienda permite comprar y vender una unidad por operación mediante
clic o flechas (izquierda/derecha para cambiar modo, arriba/abajo para elegir,
Enter para confirmar, Esc para cerrar).

| Producto | Compra | Venta | Energía recuperada |
| --- | ---: | ---: | ---: |
| Café | 5 | 2 | 15 |
| Sándwich | 8 | 4 | 30 |
| Jugo | 4 | 2 | 10 |
| Lápiz | 3 | 1 | — |
| Cuaderno de estudio | 12 | 6 | — |
| Colación del patio | — | 2 | 20 |

- Los créditos de las misiones se gastan en compras. Se comprueba saldo y
  espacio antes de cobrar; nunca se venden objetos de misión. Los materiales
  se pueden acumular, pero todavía no tienen efectos académicos.
- La energía máxima es 50 + 10 × atributo Energía (100 al comenzar). Invertir
  un punto aumenta el máximo y recupera 10 puntos. Resolver correctamente
  un desafío académico consume 20 de energía. Los errores, caminar y
  conversar no consumen energía.
- Usa un consumible desde I seleccionando su espacio y pulsando **Enter**
  o «Usar 1». Se elimina una unidad y se recupera energía hasta el máximo;
  con energía llena no se gasta el artículo. El HUD y la ficha muestran energía.
- Guardado JSON v5 conserva saldo comercial, compras y ventas por producto,
  energía, inventario y misiones. Se valida el saldo contra recompensas
  y transacciones, y las ventas contra los artículos adquiridos/recogidos.
  Los guardados v1–v4 migran a energía llena y registro comercial vacío.
- El catálogo y los valores de energía son provisionales. La cafetería
  no tiene stock limitado; Camila es comerciante, no un nuevo vínculo social.
  No hay reloj, hambre ni regeneración automática.

### Desafíos académicos (v0.9.0)

Cada NPC ofrece una segunda misión al completar la inicial y obtener al menos
20 puntos de afinidad con ella. El indicador ! y el menú R avisan cuando está
disponible. Habla otra vez con el personaje y acepta.

| Personaje | Desafío | XP | Créditos |
| --- | --- | ---: | ---: |
| Sofía | Preparando la evaluación (técnicas de estudio) | 45 | 15 |
| Martín | Depurando el código (programación) | 60 | 20 |
| Valentina | Preparando el laboratorio (pruebas de software) | 50 | 18 |

- Cada desafío presenta una pregunta, tres respuestas y una pista opcional
  (Inteligencia ≥ 6). Responder incorrectamente no consume XP ni créditos; se
  vuelve a mostrar la pregunta. No se pagan recompensas hasta acertar.
- Aceptar da 5 puntos de afinidad y acertar da 25 adicionales; resolver el
  desafío no ocupa inventario. Se muestra la explicación al acertar.
- Esc o «Intentar más tarde» deja la misión activa para retomarla; el diario
  muestra el estado DESAFÍO y sus recompensas. Las pistas y los intentos
  incorrectos no necesitan persistencia porque no alteran el estado.
- Los recursos admiten `kind = "quiz"`, misión previa, afinidad requerida,
  pregunta, tres respuestas, índice correcto (0–2), pista y explicación.
  El NPC admite `secondary_missions`, registradas después de la inicial.
- Desde JSON v4 se guardan las seis misiones. Los archivos v1/v2/v3 existentes
  con las tres misiones originales se migran sin perder avance, decisiones,
  atributos ni recompensas. Se validan requisitos previos y estados imposibles.
- Con rutas normales y las seis misiones completadas se obtienen 250 XP,
  90 créditos y 55 de afinidad por personaje. Equilibrio provisional.

### Relaciones y afinidad (v0.8.0)

- Presiona **R** para abrir el menú de relaciones. Selecciona a Sofía, Martín o
  Valentina con las flechas arriba/abajo o clic; R o Escape lo cierra.
- Cada perfil muestra descripción, ubicación habitual, afinidad de 0 a 100,
  rango, progreso al siguiente rango y número de misiones completadas.
- Rangos: Desconocido (0–19), Conocido (20–39), Amigo (40–59),
  Amigo cercano (60–79) y Confidente (80–100).
- Aceptar una misión normalmente da 5 puntos de afinidad; completarla da 20
  adicionales. Aplazar, cancelar, recoger objetos, repetir el diálogo o
  entregar de nuevo no da puntos. Cada personaje tiene su propio total.
- Martín: plan técnico da 15 al aceptar (35 al completar); negociación da 0
  al aceptar (20 al completar), a cambio de más créditos. La ruta normal da 25
  en total. Valores provisionales; los desafíos de v0.9.0 permiten llegar al rango Amigo.
- La afinidad se deriva de las etapas y decisiones guardadas, no de un contador
  duplicado. Los guardados v1/v2/v3/v4/v5 recuperan también
  la afinidad correspondiente. Cambiar los valores de diseño en una versión
  futura recalculará las relaciones preexistentes.
- Configura perfiles desde el NPC (descripción y ubicación); cada misión
  permite configurar `affinity_accept`, `affinity_complete` y las opciones
  especiales admiten `affinity_modifier`. No hay regalos ni romance; los desafíos de v0.9.0 requieren afinidad.

### Diálogos con decisiones (v0.7.0)

- Hablar con un NPC ya no activa automáticamente su misión. Avanza con E, Espacio
  o Enter hasta ver las opciones; usa ↑/↓ y Enter o clic para elegir.
- Puedes aceptar normalmente o aplazar con **Ahora no**. Esc cancela sin
  aceptar y podrás regresar al NPC después.
- Martín ofrece además dos caminos mutuamente excluyentes:
  - **Proponer un plan técnico**, Inteligencia ≥ 6: 50 XP y 15 créditos al completar.
  - **Negociar una recompensa adicional**, Carisma ≥ 7: 40 XP y 20 créditos al completar.
  - Aceptación normal: 40 XP y 15 créditos.
- Las opciones bloqueadas muestran el atributo y el mínimo. Completa primero
  las misiones de Sofía y Valentina (55 XP), abre C e invierte puntos.
- El diario muestra la decisión especial y su recompensa prevista/recibida.
  La elección queda fijada al aceptar; no puedes cambiarla ni cobrar dos veces.
- Desde el guardado JSON v3: conserva las decisiones, valida requisitos y recompensas y
  migra v1/v2 a la aceptación normal sin perder el progreso.
- Las opciones especiales se configuran en el Inspector de cada misión
  mediante `special_choices`, con ID único, etiqueta, requisito, bonificación
  y respuesta. Por ahora las ramas afectan la aceptación y recompensa, no
  los objetivos ni el mapa.

### Niveles y atributos (v0.6.0)

- Presiona **C** para abrir la ficha del estudiante: nivel, XP total, barra hacia el
  nivel siguiente, créditos, atributos y puntos disponibles.
- El primer ascenso ocurre a los **50 XP totales**; los siguientes umbrales son
  150, 300, 500… (el costo del próximo nivel es 50 × nivel actual).
- Cada ascenso otorga 3 puntos para distribuir entre Inteligencia, Carisma,
  Energía, Disciplina y Creatividad. Todos comienzan en 5; cada punto aumenta
  un atributo en 1. Los puntos no se pueden gastar más de una vez ni reasignar.
- Usa las flechas arriba/abajo y Enter, o los botones +1, para mejorar un atributo.
  C o Esc cierra la ficha. No puede superponerse con otros menús o diálogos.
- Las tres misiones iniciales con aceptación normal suman 95 XP y permiten llegar al nivel 2 con 45/100 XP
  hacia el nivel 3. Inteligencia y Carisma desbloquean opciones de diálogo desde v0.7.0; los demás atributos aún no tienen efectos.
- Desde JSON v2 se conservan los puntos invertidos. Los archivos de guardado v1
  de v0.5.0 pueden cargarse: conservan su XP, calculan el nivel y dejan todos los
  puntos ganados sin asignar. El siguiente guardado usa v5.

### Guardado manual (v0.5.0)

- Durante la exploración, presiona **F5** o **K** para guardar y **F9** o **L** para cargar.
  K y L son alternativas cuando el editor de Godot intercepta las teclas F5/F9.
- Se guarda un único archivo local, `user://savegame.json`, con formato JSON versionado.
  Guardar otra vez reemplaza esa ranura; cargar vuelve al último guardado y descarta el
  progreso posterior que no se haya guardado.
- El archivo conserva el escenario/posición, todas las etapas de las misiones,
  la misión rastreada, los 12 espacios del inventario, objetos comunes ya recogidos,
  XP, créditos, energía, registro comercial y distribución de atributos. La visibilidad de los objetos de misión se deriva de su etapa.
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
  30 XP / 12 créditos (Valentina). Total con aceptación normal: 95 XP y 37 créditos.
- Son valores provisionales de diseño. La XP permite subir de nivel y asignar atributos; los créditos se gastan en cafetería desde v0.10.0.
- J o Esc cierra el diario. El movimiento y las interacciones con el mapa se
  bloquean mientras está abierto; no se superpone con el inventario ni diálogos.

### Inventario (v0.3.0)

- Abre la mochila con **I**. Tiene 12 espacios, navegación con flechas/clic y detalles de objetos.
- Los objetos de misión aparecen en el inventario al recogerlos y desaparecen al entregarlos.
  No se pueden descartar; si no hay espacio, el objeto permanece en el mapa y la misión no avanza.
- Los objetos comunes se acumulan hasta 9 por espacio. Hay dos lápices y una colación en el mapa
  para probar el sistema. El botón **Descartar 1** elimina una unidad del objeto común seleccionado
  (no la deja en el suelo); la colación recupera energía desde v0.10.0.
- Mientras la mochila está abierta, el personaje no se mueve ni interactúa con el mapa.
  Se cierra con I o Esc; no interrumpe diálogos activos.

### NPC y misiones reutilizables

El juego contiene tres misiones iniciales de búsqueda y entrega, más los tres desafíos académicos descritos arriba:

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
| ↑ / ↓, Enter o clic (opciones de diálogo) | Seleccionar y confirmar decisión |
| Esc | Cerrar diálogo, inventario, diario o ficha |
| C | Abrir/cerrar ficha del personaje |
| R | Abrir/cerrar relaciones |
| ↑ / ↓ o clic (relaciones abiertas) | Seleccionar personaje |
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
- `scripts/dialogue_choice.gd`: recurso de opción, requisitos, respuesta y bonificaciones.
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
- `scenes/relationships.tscn` y `scripts/relationships_panel.gd`: menú de perfiles y afinidad.
- `scripts/save_manager.gd`: captura, validación, escritura, carga y migración del archivo local.
- `tests/`: pruebas automatizadas de integración y guardado.

### Verificación

Validado con Godot 4.8 Standard en modo headless. Desde la raíz del proyecto:

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . res://tests/smoke_test.tscn
godot --headless --path . res://tests/save_test.tscn
godot --headless --path . res://tests/dialogue_test.tscn
godot --headless --path . res://tests/relationships_test.tscn
godot --headless --path . res://tests/academic_test.tscn
godot --headless --path . res://tests/economy_test.tscn
```

Resultados esperados: `RESULT: 126/126 passed`, `SAVE RESULT: 49/49 passed`, `DIALOGUE RESULT: 32/32 passed`, `RELATIONSHIPS RESULT: 32/32 passed`, `ACADEMIC RESULT: 36/36 passed` y `ECONOMY RESULT: 41/41 passed`. Las pruebas de guardado usan archivos temporales independientes del guardado real. En Windows, sustituye `godot` por la ruta
al ejecutable de Godot (preferiblemente la variante console).

### Pendiente

Equipamiento, uso de consumibles, economía (tiendas y compras), efectos de los atributos, tipos de misión adicionales, más desbloqueos por afinidad, sistema de horario, actividades sociales, ramificación narrativa más profunda, arte definitivo, sonido,
transiciones entre escenarios, autoguardado, múltiples ranuras y migraciones de archivos entre futuras versiones.
