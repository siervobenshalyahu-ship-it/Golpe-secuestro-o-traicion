# Golpe, secuestro o traición

Juego 3D en tercera persona para Android, hecho en **Godot 4.3 o superior** (GDScript).
Todo el escenario, los personajes, los enemigos y los sonidos se generan por código: no hay modelos, texturas ni audio externos. Los diálogos se leen en voz alta con la voz del teléfono (botón «Voz» arriba a la derecha).
Obra de ficción inspirada en hechos reales. Los personajes son inventados y el poder se representa con cargos.

## Cómo compilar el APK

1. Instala **Godot 4.3+** (versión estándar, no .NET): https://godotengine.org/download
2. Abre Godot, pulsa **Importar** y elige el archivo `project.godot` de esta carpeta.
3. Prueba primero en la computadora con **F5** (flechas para moverte, Espacio para disparar, arrastrar con el mouse en la mitad derecha para mirar).
4. Instala las plantillas de exportación: **Editor > Administrar plantillas de exportación > Descargar e instalar**.
5. Instala lo que pide Android:
   - **JDK 17** (OpenJDK).
   - **Android SDK** con *platform-tools*, *build-tools 34* y *platform 34* (lo más fácil es instalar Android Studio y abrir su SDK Manager).
6. En Godot: **Editor > Configuración del editor > Export > Android**, y rellena:
   - *Java SDK Path*: la carpeta del JDK 17.
   - *Android SDK Path*: la carpeta del SDK.
   - *Debug Keystore*: si no tienes uno, créalo con
     `keytool -keyalg RSA -genkeypair -alias androiddebugkey -keypass android -keystore debug.keystore -storepass android -dname "CN=Android Debug,O=Android,C=US" -validity 9999`
     (usuario `androiddebugkey`, clave `android`).
7. **Proyecto > Exportar > Añadir > Android**. Deja *Use Gradle Build* desactivado.
   Pon un nombre de paquete, por ejemplo `com.tuusuario.golpesecuestro`.
8. Pulsa **Exportar proyecto**, elige el nombre `golpe.apk` y desmarca *Export With Debug* si quieres la versión final.
9. Pasa el APK al celular e instálalo (permite instalar apps de origen desconocido).

## Cómo se juega

- **Joystick izquierdo:** moverte. **Arrastrar en la mitad derecha:** mirar.
- **FUEGO:** dispara con asistencia de apuntado. **COBERTURA:** te agachas y recibes la mitad del daño.
- Cada capítulo: salto de tiempo, resumen, mensajes del teléfono (¿en cuál confías?), interludio (minijuego de radio o de señales de luz), misión 3D, decisión e infiltrado.
- Misiones: avisar a los vecinos, defender una antena, apagar antenas de control, rescatar civiles, cruzar hasta el refugio y combatir al Dron Nodriza (jefe).
- Te acompañan milicianos, colectivos y gente del barrio: disparan a los drones y gritan consignas (se oyen tiros y gritos).
- Lugares: barrio, avenida y la plaza del Palacio de Miraflores. Las baterías antiaéreas derriban helicópteros: los ves caer en llamas.
- Los defensores se mueven entre barricadas y se agachan; los milicianos llevan lanzamisiles contra los helicópteros, que llevan soldados a bordo y caen en llamas.
- Botón **EMP** (o tecla E): onda que daña a los drones cercanos, se recarga en 14 s. Los drones sueltan botiquines.
- Siete capítulos, con el tiempo pasando entre uno y otro: +9 días, +6 semanas, +4 meses, +8 meses, +1 año.
- Cuatro protagonistas con estadísticas distintas: miliciano, colectivo, soldado y hombre de a pie.
- La historia se reescribe con tus decisiones: confianza, claridad, infiltrados activos, pacto, culpa y civiles salvados cambian los textos, la cantidad de enemigos y el final.
- Nueve finales posibles, según la ruta (evitar, permitir o escalar) y cómo manejaste a los infiltrados.

## Estructura

| Archivo | Qué hace |
| --- | --- |
| `scripts/main.gd` | Flujo del juego, capítulos, combate e infiltrados |
| `scripts/story_data.gd` | Textos, capítulos, finales y reglas de reescritura (aquí cambias la historia) |
| `scripts/city_world.gd` | Ciudad 3D: edificios, luces, niebla, fuego y explosiones |
| `scripts/player.gd` | Jugador en tercera persona, cámara y disparo |
| `scripts/enemy.gd`, `bullet.gd` | Drones, helicópteros y proyectiles |
| `scripts/touch_controls.gd` | Joystick, mirar y botones táctiles |
| `scripts/ui.gd`, `hud.gd` | Pantallas de historia y HUD |
| `scripts/game_state.gd` | Estadísticas de la partida |

## Notas

- Usa el renderizador **Compatibility** para que corra en la mayoría de celulares.
- No incluye sonido. Para agregarlo, coloca archivos `.ogg` y reprodúcelos con un `AudioStreamPlayer`.
- El código no se pudo probar dentro de Godot al escribirlo. Si el editor muestra un error, copia el mensaje completo para corregirlo.
