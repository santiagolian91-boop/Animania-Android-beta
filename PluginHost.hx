package ae;

#if PLUGINS
import flixel.FlxG;
import hscript.Interp;
import hscript.Parser;
#end

/**
 * Carga los plugins (hscript) de content/plugins y les avisa de lo que pasa en los menús y en el juego.
 * Ganchos disponibles: onFreeplayCreate(state), onFreeplayUpdate(state, elapsed),
 * onPlayCreate(state), onPlayUpdate(state, elapsed), onPlayBeat(state, beat),
 * onPlayEvent(state, nombre, datos), onPlayDestroy(state).
 */
class PluginHost
{
	public static var loaded(default, null):Int = 0;
	public static var errors(default, null):Array<String> = [];

	#if PLUGINS
	static var interps:Array<Interp> = [];
	#end

	public static function load():Void
	{
		loaded = 0;
		errors = [];
		#if (PLUGINS && sys)
		interps = [];
		var dir:String = Paths.pluginDir;
		if (dir == '' || !sys.FileSystem.exists(dir) || !sys.FileSystem.isDirectory(dir))
			return;
		for (f in sys.FileSystem.readDirectory(dir))
		{
			if (!(StringTools.endsWith(f, '.hx') || StringTools.endsWith(f, '.hxs') || StringTools.endsWith(f, '.script')))
				continue;
			try
			{
				var parser:Parser = new Parser();
				var expr = parser.parseString(sys.io.File.getContent(dir + '/' + f));
				var it:Interp = new Interp();
				expose(it);
				it.execute(expr);
				interps.push(it);
				loaded++;
			}
			catch (e:Dynamic)
			{
				errors.push(f + ': ' + Std.string(e));
				trace('Plugin ' + f + ' fallo: ' + e);
			}
		}
		#end
	}

	#if PLUGINS
	static function expose(it:Interp):Void
	{
		it.variables.set('Plug', Plug);
		it.variables.set('FlxG', FlxG);
		it.variables.set('Math', Math);
		it.variables.set('Std', Std);
		it.variables.set('trace', Reflect.makeVarArgs(function(a:Array<Dynamic>):Dynamic
		{
			Plug.log(a.join(' '));
			return null;
		}));
	}
	#end

	public static function call(fn:String, args:Array<Dynamic>):Void
	{
		#if PLUGINS
		for (it in interps)
		{
			var f:Dynamic = it.variables.get(fn);
			if (f != null && Reflect.isFunction(f))
			{
				try
				{
					Reflect.callMethod(null, f, args);
				}
				catch (e:Dynamic)
				{
					trace('Plugin ' + fn + ' fallo: ' + e);
				}
			}
		}
		#end
	}
}
