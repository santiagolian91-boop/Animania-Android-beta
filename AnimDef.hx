package ae.data;

/** Una animación de un personaje o de un prop (formato de V-Slice). */
class AnimDef
{
	public var name:String = '';
	public var prefix:String = '';
	public var offsets:Array<Float> = [0, 0];
	public var looped:Bool = false;
	public var fps:Float = 24;
	public var indices:Array<Int> = [];
	public var flipX:Bool = false;

	public function new() {}

	public static function fromJson(a:Dynamic):AnimDef
	{
		var d:AnimDef = new AnimDef();
		d.name = Jx.str(a, 'name');
		d.prefix = Jx.str(a, 'prefix', d.name);
		d.offsets = Jx.pair(a, 'offsets');
		d.looped = Jx.bool(a, 'looped', false);
		d.fps = Jx.flt(a, 'frameRate', 24);
		for (i in Jx.arr(a, 'frameIndices'))
			d.indices.push(Std.int(Std.parseFloat(Std.string(i))));
		d.flipX = Jx.bool(a, 'flipX', false);
		return d;
	}
}
