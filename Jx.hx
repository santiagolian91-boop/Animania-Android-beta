package ae;

/** Lectura segura de campos de JSON (Dynamic) con valores por defecto. */
class Jx
{
	public static function has(o:Dynamic, k:String):Bool
	{
		return o != null && Reflect.hasField(o, k) && Reflect.field(o, k) != null;
	}

	public static function str(o:Dynamic, k:String, d:String = ''):String
	{
		return has(o, k) ? Std.string(Reflect.field(o, k)) : d;
	}

	public static function flt(o:Dynamic, k:String, d:Float = 0):Float
	{
		if (!has(o, k))
			return d;
		var f:Float = Std.parseFloat(Std.string(Reflect.field(o, k)));
		return Math.isNaN(f) ? d : f;
	}

	public static function bool(o:Dynamic, k:String, d:Bool = false):Bool
	{
		return has(o, k) ? (Reflect.field(o, k) == true) : d;
	}

	public static function arr(o:Dynamic, k:String):Array<Dynamic>
	{
		if (!has(o, k))
			return [];
		var v:Dynamic = Reflect.field(o, k);
		return Std.isOfType(v, Array) ? v : [];
	}

	/** Lee [x, y]; si no existe devuelve los valores por defecto. */
	public static function pair(o:Dynamic, k:String, dx:Float = 0, dy:Float = 0):Array<Float>
	{
		var v:Dynamic = has(o, k) ? Reflect.field(o, k) : null;
		if (v != null && Std.isOfType(v, Array))
		{
			var a:Array<Dynamic> = v;
			var x:Float = a.length > 0 ? Std.parseFloat(Std.string(a[0])) : dx;
			var y:Float = a.length > 1 ? Std.parseFloat(Std.string(a[1])) : dy;
			return [Math.isNaN(x) ? dx : x, Math.isNaN(y) ? dy : y];
		}
		return [dx, dy];
	}

	/** Parsea JSON (acepta BOM). Devuelve null si el texto no es válido. */
	public static function parse(text:Null<String>):Dynamic
	{
		if (text == null)
			return null;
		if (text.length > 0 && text.charCodeAt(0) == 0xFEFF)
			text = text.substr(1);
		try
		{
			return haxe.Json.parse(text);
		}
		catch (e:Dynamic)
		{
			trace('JSON invalido: ' + e);
			return null;
		}
	}
}
