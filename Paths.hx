package ae;

import flixel.FlxG;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxAtlasFrames;
import openfl.display.BitmapData;
import openfl.media.Sound;
import openfl.utils.Assets;
#if sys
import sys.FileSystem;
import sys.io.File;
#end

/**
 * Acceso a archivos. Primero se busca en la carpeta externa de contenido (el contenido de la
 * carpeta "assets" de Animania) y, si no está, en los assets que trae el propio APK.
 */
class Paths
{
	public static var contentRoot(default, null):String = '';
	public static var pluginDir(default, null):String = '';

	static var sounds:Map<String, Sound> = new Map<String, Sound>();

	public static function init():Void
	{
		var base:String = StorageUtil.baseDirectory();
		var root:String = base + '/content';
		pluginDir = root + '/plugins';
		StorageUtil.ensureDir(root);
		StorageUtil.ensureDir(pluginDir);
		// Si copiaron la carpeta "assets" entera (en vez de su contenido), se usa esa.
		if (!isDir(root + '/data/songs') && isDir(root + '/assets/data/songs'))
			root = root + '/assets';
		contentRoot = root;
	}

	static function isDir(p:String):Bool
	{
		#if sys
		return FileSystem.exists(p) && FileSystem.isDirectory(p);
		#else
		return false;
		#end
	}

	/** Ruta real en disco si el archivo existe en la carpeta externa; si no, null. */
	public static function file(key:String):Null<String>
	{
		#if sys
		var p:String = contentRoot + '/' + key;
		if (FileSystem.exists(p) && !FileSystem.isDirectory(p))
			return p;
		#end
		return null;
	}

	public static function exists(key:String):Bool
	{
		return file(key) != null || Assets.exists('assets/' + key);
	}

	public static function text(key:String):Null<String>
	{
		#if sys
		var p:Null<String> = file(key);
		if (p != null)
			return File.getContent(p);
		#end
		var b:String = 'assets/' + key;
		return Assets.exists(b) ? Assets.getText(b) : null;
	}

	public static function bitmap(key:String):Null<BitmapData>
	{
		#if sys
		var p:Null<String> = file(key);
		if (p != null)
		{
			try
			{
				return BitmapData.fromFile(p);
			}
			catch (e:Dynamic)
			{
				trace('No se pudo leer la imagen ' + p + ': ' + e);
				return null;
			}
		}
		#end
		var b:String = 'assets/' + key;
		return Assets.exists(b) ? Assets.getBitmapData(b, false) : null;
	}

	/** Imagen en caché por clave. `key` incluye la extensión, p. ej. "shared/images/stage/bg.png". */
	public static function image(key:String):Null<FlxGraphic>
	{
		var cached:FlxGraphic = FlxG.bitmap.get(key);
		if (cached != null)
			return cached;
		var bmd:Null<BitmapData> = bitmap(key);
		if (bmd == null)
			return null;
		var g:FlxGraphic = FlxGraphic.fromBitmapData(bmd, false, key);
		g.persist = true;
		return g;
	}

	/** Busca la imagen en shared/images y luego en images (así las separa Animania). */
	public static function imageAny(rel:String):Null<FlxGraphic>
	{
		var g:Null<FlxGraphic> = image('shared/images/' + rel + '.png');
		return (g != null) ? g : image('images/' + rel + '.png');
	}

	/** Atlas Sparrow (png + xml) a partir de la ruta sin extensión. */
	public static function sparrow(noExt:String):Null<FlxAtlasFrames>
	{
		var g:Null<FlxGraphic> = image(noExt + '.png');
		var xml:Null<String> = text(noExt + '.xml');
		if (g == null || xml == null)
			return null;
		return FlxAtlasFrames.fromSparrow(g, xml);
	}

	public static function sparrowAny(rel:String):Null<FlxAtlasFrames>
	{
		var f:Null<FlxAtlasFrames> = sparrow('shared/images/' + rel);
		return (f != null) ? f : sparrow('images/' + rel);
	}

	public static function sound(key:String):Null<Sound>
	{
		var c:Sound = sounds.get(key);
		if (c != null)
			return c;
		var s:Sound = null;
		#if sys
		var p:Null<String> = file(key);
		if (p != null)
		{
			try
			{
				s = Sound.fromFile(p);
			}
			catch (e:Dynamic)
			{
				trace('No se pudo leer el audio ' + p + ': ' + e);
			}
		}
		#end
		if (s == null)
		{
			var b:String = 'assets/' + key;
			if (Assets.exists(b))
				s = Assets.getSound(b);
		}
		if (s != null)
			sounds.set(key, s);
		return s;
	}

	/** Nombres dentro de una carpeta del contenido externo. */
	public static function listDir(dirKey:String):Array<String>
	{
		#if sys
		var p:String = contentRoot + '/' + dirKey;
		if (isDir(p))
			return FileSystem.readDirectory(p);
		#end
		return [];
	}

	public static function clearCache():Void
	{
		FlxG.bitmap.clearCache();
		sounds = new Map<String, Sound>();
	}
}
