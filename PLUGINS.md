# Plugins

Los plugins son scripts **hscript** (extensiones `.hx`, `.hxs` o `.script`) en la carpeta
`content/plugins/`. Se cargan al abrir el engine; el menú muestra cuántos se cargaron.

## Ganchos

Define funciones con estos nombres y el engine las llama:

| Función | Cuándo |
|---|---|
| `onFreeplayCreate(state)` | al abrir el menú de canciones |
| `onFreeplayUpdate(state, elapsed)` | cada frame del menú |
| `onPlayCreate(state)` | al empezar una canción |
| `onPlayUpdate(state, elapsed)` | cada frame durante la canción |
| `onPlayBeat(state, beat)` | en cada beat |
| `onPlayEvent(state, nombre, datos)` | cuando se dispara un evento del chart |
| `onPlayDestroy(state)` | al salir de la canción |

## Qué pueden usar

`Plug`, `FlxG`, `Math`, `Std` y `trace`. `Plug` ofrece:

- `Plug.text(state, x, y, "texto", tamaño)` agrega un texto y lo devuelve.
- `Plug.sprite(state, "images/ruta/imagen.png", x, y)` agrega una imagen del contenido.
- `Plug.tween(objeto, {alpha: 0}, segundos)` anima propiedades.
- `Plug.readText("data/archivo.json")` lee un texto del contenido.
- `Plug.log(valor)` escribe en el log.

## Ejemplo

```haxe
// content/plugins/saludo.hx
var etiqueta = null;

function onFreeplayCreate(state) {
	etiqueta = Plug.text(state, 430, 690, "Plugin cargado", 18);
}

function onPlayBeat(state, beat) {
	if (beat == 8)
		Plug.log("llegamos al beat 8");
}
```

Los errores de un plugin no tumban el juego: se anotan en el log y se ignora ese gancho.
