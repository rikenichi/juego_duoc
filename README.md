# juego_duoc

RPG 2D de ambientación estudiantil desarrollado originalmente en Godot 4.3 Standard.

## Versión del motor y actualización prevista

El proyecto original se desarrolló con **Godot 4.3**. La reconstrucción mantiene
esa versión como base de configuración y se actualizará a **Godot 4.8 Standard**,
con GDScript y el renderizador Compatibility. La compatibilidad inicial con 4.8
ya fue verificada mediante pruebas automatizadas; queda pendiente formalizar la
migración de la configuración del proyecto y realizar una comprobación visual.

## Prototipo v0.1.0 — El cuaderno perdido

Reconstrucción de la primera versión del juego. La ambientación, los personajes y sus
dibujos son originales y provisionales; no se requieren paquetes de recursos externos.

### Cómo jugar

1. Clona este repositorio o usa **Code → Download ZIP** y extrae el archivo.
2. En el administrador de proyectos de Godot 4 Standard, elige **Importar** y selecciona `project.godot`.
3. Abre el proyecto y presiona **F5**.
4. Habla con Sofía en el patio, busca su cuaderno en la sala de estudio y regresa.

| Tecla | Acción |
| --- | --- |
| WASD / flechas | Moverse |
| E | Interactuar / avanzar diálogo |
| Espacio / Enter | Avanzar diálogo |
| Esc | Cerrar diálogo |

El cuaderno aparece al aceptar la misión y desaparece al recogerlo. El indicador superior
muestra el objetivo actual. Los diálogos bloquean el movimiento. El proyecto utiliza
GDScript y el renderizador Compatibility.

### Organización

- `project.godot`: configuración y autoload de GameState.
- `scenes/campus.tscn`: patio, sala de estudio, personajes, colisiones y HUD.
- `scripts/game_state.gd`: estado de misión, transiciones y señal de actualización.
- `scripts/player.gd`: movimiento y animación básica.
- `scripts/campus.gd`: interacciones y escenario de prueba.
- `scripts/prop.gd`: dibujos provisionales de NPC y objetos.
- `scripts/hud.gd`: diálogos e indicador de objetivos.
- `tests/`: prueba automatizada de integración.

### Verificación

Validado con Godot 4.8 Standard en modo headless. Desde la raíz del proyecto:

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . res://tests/smoke_test.tscn
```

Resultado esperado: `RESULT: 19/19 passed`. En Windows, sustituye `godot` por la ruta
al ejecutable de Godot (preferiblemente la variante console).

### Pendiente

Arte y animaciones definitivos, más NPC, inventario general, decisiones, misiones
adicionales, sonido y guardado/carga de partidas. El avance del cuaderno se conserva
solo durante la sesión actual. Los elementos de la escena están preparados para iterar.
