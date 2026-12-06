package ae;

import flixel.FlxSprite;
import flixel.FlxState;
import flixel.text.FlxText;
import flixel.tweens.FlxTween;

/** API que ven los plugins (scripts hscript de la carpeta content/plugins). */
@:keep
class Plug
{
	/** Agrega un texto al estado y lo devuelve. */
	public static function text(state:FlxState, x:Float, y:Float, s:String, size:Int = 24):FlxText
	{
		var t:FlxText = new FlxText(x, y, 0, s, size);
		t.scrollFactor.set();
		state.add(t);
		return t;
	}

	/** Agrega una imagen del contenido (ruta relativa con extension, p. ej. "images/menus/logo.png"). */
	public static function sprite(state:FlxState, path:String, x:Float, y:Float):Null<FlxSprite>
	{
		var g = Paths.image(path);
		if (g == null)
			return null;
		var s:FlxSprite = new FlxSprite(x, y);
		s.loadGraphic(g);
		s.scrollFactor.set();
		state.add(s);
		return s;
	}

	public static function tween(obj:Dynamic, props:Dynamic, secs:Float):Void
	{
		FlxTween.tween(obj, props, secs);
	}

	public static function readText(path:String):Null<String>
	{
		return Paths.text(path);
	}

	public static function log(v:Dynamic):Void
	{
		trace('[plugin] ' + Std.string(v));
	}
}
