package mobile;

import flixel.FlxG;

/**
 * Lectura unificada de punteros: dedos en móvil, botón izquierdo del ratón en PC
 * (así puedes probar los controles sin teléfono).
 */
class Pointers
{
	static var cache:Array<PointerInfo> = [];

	/** Punteros que están tocando la pantalla en este momento. */
	public static function active():Array<PointerInfo>
	{
		cache = [];
		#if FLX_TOUCH
		for (t in FlxG.touches.list)
		{
			if (t.pressed)
				cache.push({id: t.touchPointID, x: t.screenX, y: t.screenY, justPressed: t.justPressed});
		}
		#end
		// En móvil no se usa el ratón: el sistema lo emula a partir del toque y se duplicaría.
		#if (FLX_MOUSE && !mobile)
		if (cache.length == 0 && FlxG.mouse.pressed)
			cache.push({id: -1, x: FlxG.mouse.screenX, y: FlxG.mouse.screenY, justPressed: FlxG.mouse.justPressed});
		#end
		return cache;
	}
}
