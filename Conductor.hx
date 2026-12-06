package ae;

/** Mapa de tempo de V-Slice (timeChanges): milisegundos <-> beats. */
class Conductor
{
	public static var songPosition:Float = 0;
	public static var bpm(default, null):Float = 100;
	public static var crochet(default, null):Float = 600;
	public static var stepCrochet(default, null):Float = 150;

	/** Cada punto: [tiempo en ms, beat, bpm]. */
	static var pts:Array<Array<Float>> = [[0, 0, 100]];

	public static function setup(timeChanges:Array<Dynamic>):Void
	{
		var list:Array<Dynamic> = timeChanges.copy();
		list.sort(function(a:Dynamic, b:Dynamic):Int
		{
			var x:Float = Jx.flt(a, 't');
			var y:Float = Jx.flt(b, 't');
			return x < y ? -1 : (x > y ? 1 : 0);
		});
		pts = [];
		for (c in list)
		{
			var t:Float = Jx.flt(c, 't');
			var bp:Float = Jx.flt(c, 'bpm', 100);
			var b:Float = 0;
			if (pts.length > 0)
			{
				var p:Array<Float> = pts[pts.length - 1];
				b = Jx.has(c, 'b') ? Jx.flt(c, 'b') : p[1] + (t - p[0]) * p[2] / 60000;
			}
			else if (Jx.has(c, 'b'))
				b = Jx.flt(c, 'b');
			pts.push([t, b, bp]);
		}
		if (pts.length == 0)
			pts = [[0, 0, 100]];
		update(0);
	}

	static function idxT(t:Float):Int
	{
		var i:Int = 0;
		for (j in 0...pts.length)
		{
			if (pts[j][0] <= t)
				i = j;
		}
		return i;
	}

	public static function beatAt(t:Float):Float
	{
		var p:Array<Float> = pts[idxT(t)];
		return p[1] + (t - p[0]) * p[2] / 60000;
	}

	/** Actualiza bpm / crochet / stepCrochet para la posición dada. */
	public static function update(pos:Float):Void
	{
		bpm = pts[idxT(pos)][2];
		crochet = 60000 / bpm;
		stepCrochet = crochet / 4;
	}
}
