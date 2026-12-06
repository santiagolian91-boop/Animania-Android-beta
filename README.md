# Animania Engine

Engine propio (HaxeFlixel) para Android que **lee el contenido de Animania tal cual**, sin port ni
conversión: canciones, charts, personajes y escenarios en formato V-Slice, con controles táctiles
(hitbox, middlescroll, downscroll) y una carpeta de plugins para modificar los menús.

> Versión 0.1. El código **no se ha podido compilar ni probar todavía** (se escribió sin un
> compilador de Haxe a mano). Si GitHub Actions falla, copia el log del paso en rojo y se corrige.

## Instalar el contenido (una sola vez)

1. Instala el APK y ábrelo una vez: crea la carpeta de contenido.
2. Copia **el contenido** de la carpeta `assets` de tu Animania (`data`, `shared`, `images`,
   `songs`, `music`...) dentro de:

   `Android/media/com.animania.engine/content/`

   (También funciona si copias la carpeta `assets` completa dentro de `content/`.)
3. Abre el engine: en el menú aparecen las canciones. Toca una para elegirla y toca otra vez (o
   pulsa **A**) para jugar. **Izq/Der** cambian la dificultad. **X** abre los ajustes.

Si el menú dice "No se encontro contenido", la ruta que muestra en pantalla es la carpeta donde hay
que copiar los archivos.

## Qué lee del contenido de Animania

| Archivo | Para qué |
|---|---|
| `data/songs/<id>/<id>-metadata.json` y `-chart.json` | notas, sustains, eventos, BPM, personajes, escenario |
| `songs/<id>/Inst.ogg`, `Voices-<personaje>.ogg` | audio |
| `data/characters/<id>.json` + atlas Sparrow (`.png` + `.xml`) | personajes |
| `data/stages/<id>.json` | escenario (objetos, posiciones, zoom de cámara) |

Eventos de cámara soportados: `FocusCamera`, `ZoomCamera`, `AddCameraZoom`, `SetCameraBop`,
`PlayAnimation`.

## Controles táctiles

Hitbox de 4 carriles con tres layouts (`STANDARD`, `ARROWS`, `BOTTOM`), middlescroll, downscroll,
opacidad y vibración. El layout `ARROWS` activa el middlescroll solo. En **Ajustes** hay un preset
"tipo FNF Mobile". El botón de pausa está arriba a la derecha.

## Plugins (para modificar los menús)

Pon archivos `.hx` (hscript) en `Android/media/com.animania.engine/content/plugins/`. Ver
`docs/PLUGINS.md` con los ganchos disponibles y un ejemplo.

## Todavía no soporta

- Personajes y objetos hechos con atlas de **Adobe Animate** (`Animation.json`): salen como un
  bloque de color con el mismo nombre. (Tadano, de Phone Call, es uno de ellos.)
- Scripts de canciones/personajes de Animania (`.hx` / `.script`) y sus mecánicas propias.
- Los menús propios de Animania, los estilos de notas propios, iconos de salud y videos.

Cada una de esas piezas se puede ir añadiendo en versiones siguientes.

## Compilar el APK sin instalar nada

1. Crea un repositorio en GitHub y sube el contenido de esta carpeta.
   (Alternativa de un solo archivo: copia `build-apk.yml` a `.github/workflows/` y ya, trae todo dentro.)
2. Pestaña **Actions** → *Compilar APK de Android* → **Run workflow**.
3. Al terminar, descarga el artefacto **AnimaniaEngine-apk**.

Versiones: Haxe 4.3.7, lime 8.2.2, openfl 9.4.1, flixel 5.9.0, hscript 2.5.0, hxcpp 4.3.2, NDK r21e, JDK 17.

En PC: `haxelib run lime test windows` (el contenido va en la carpeta `content` junto al ejecutable;
ratón = dedo; teclas D F J K o flechas; ESC pausa).

## Licencia

MIT (ver `LICENSE`). El contenido de Animania pertenece a sus autores y no se incluye.
