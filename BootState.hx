package ae;

import flixel.FlxG;
import flixel.FlxState;

/** Arranque: localiza la carpeta de contenido, carga los plugins y abre el menú. */
class BootState extends FlxState
{
	override public function create():Void
	{
		super.create();
		#if (FLX_MOUSE && mobile)
		FlxG.mouse.visible = false;
		#end
		Paths.init();
		PluginHost.load();
		FlxG.switchState(new FreeplayState());
	}
}
