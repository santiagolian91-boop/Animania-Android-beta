package ae;

#if sys
import sys.FileSystem;
#end

/** Dónde vive el contenido del juego en cada plataforma. */
class StorageUtil
{
	/** Carpeta base del motor. En Android: Android/media/<paquete> (se ve desde cualquier gestor de archivos). */
	public static function baseDirectory():String
	{
		#if android
		var pkg:String = 'com.animania.engine';
		try
		{
			var p:String = lime.app.Application.current.meta.get('packageName');
			if (p != null && p != '')
				pkg = p;
		}
		catch (e:Dynamic) {}
		var dir:String = '/storage/emulated/0/Android/media/' + pkg;
		if (ensureDir(dir))
			return dir;
		var alt:String = lime.system.System.applicationStorageDirectory;
		ensureDir(alt);
		return alt;
		#elseif sys
		return haxe.io.Path.directory(Sys.programPath());
		#else
		return '';
		#end
	}

	/** Crea una carpeta y todas las anteriores. Devuelve true si existe al terminar. */
	public static function ensureDir(path:String):Bool
	{
		#if sys
		try
		{
			if (FileSystem.exists(path))
				return FileSystem.isDirectory(path);
			var acc:String = (path.charAt(0) == '/') ? '' : null;
			for (seg in path.split('/'))
			{
				if (seg == '')
					continue;
				acc = (acc == null) ? seg : acc + '/' + seg;
				if (!FileSystem.exists(acc))
					FileSystem.createDirectory(acc);
			}
			return FileSystem.exists(path);
		}
		catch (e:Dynamic)
		{
			return false;
		}
		#else
		return false;
		#end
	}
}
