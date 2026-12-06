package ae.data;

/** Un objeto decorativo del escenario. */
class StageProp
{
	public var name:String = '';
	public var z:Int = 0;
	public var x:Float = 0;
	public var y:Float = 0;
	public var sx:Float = 1;
	public var sy:Float = 1;
	public var scrollX:Float = 1;
	public var scrollY:Float = 1;
	public var alpha:Float = 1;
	public var angle:Float = 0;
	public var asset:String = '';
	public var anims:Array<AnimDef> = [];
	public var startAnim:String = '';
	public var flipX:Bool = false;
	public var flipY:Bool = false;

	public function new() {}
}

/** Posición de un personaje (bf, dad o gf) dentro del escenario. */
class StageChar
{
	public var z:Int = 0;
	public var x:Float = 0;
	public var y:Float = 0;
	public var camX:Float = 0;
	public var camY:Float = 0;

	public function new() {}
}

/** Escenario en formato V-Slice: data/stages/<id>.json. */
class VSliceStage
{
	public var cameraZoom:Float = 0.9;
	public var props:Array<StageProp> = [];
	public var bf:Null<StageChar> = null;
	public var dad:Null<StageChar> = null;
	public var gf:Null<StageChar> = null;

	public function new() {}

	public static function load(id:String):Null<VSliceStage>
	{
		var j:Dynamic = Jx.parse(Paths.text('data/stages/' + id + '.json'));
		if (j == null)
			return null;
		var s:VSliceStage = new VSliceStage();
		s.cameraZoom = Jx.flt(j, 'cameraZoom', 0.9);

		for (pj in Jx.arr(j, 'props'))
		{
			var p:StageProp = new StageProp();
			p.name = Jx.str(pj, 'name');
			p.z = Std.int(Jx.flt(pj, 'zIndex', 0));
			var pos:Array<Float> = Jx.pair(pj, 'position');
			p.x = pos[0];
			p.y = pos[1];
			var sc:Dynamic = Reflect.field(pj, 'scale');
			if (sc != null && Std.isOfType(sc, Array))
			{
				var a:Array<Dynamic> = sc;
				p.sx = a.length > 0 ? Std.parseFloat(Std.string(a[0])) : 1;
				p.sy = a.length > 1 ? Std.parseFloat(Std.string(a[1])) : p.sx;
			}
			else if (sc != null)
			{
				p.sx = Std.parseFloat(Std.string(sc));
				p.sy = p.sx;
			}
			var scr:Array<Float> = Jx.pair(pj, 'scroll', 1, 1);
			p.scrollX = scr[0];
			p.scrollY = scr[1];
			p.alpha = Jx.flt(pj, 'alpha', 1);
			p.angle = Jx.flt(pj, 'angle', 0);
			p.asset = Jx.str(pj, 'assetPath');
			p.startAnim = Jx.str(pj, 'startingAnimation');
			p.flipX = Jx.bool(pj, 'flipX', false);
			p.flipY = Jx.bool(pj, 'flipY', false);
			for (a in Jx.arr(pj, 'animations'))
				p.anims.push(AnimDef.fromJson(a));
			s.props.push(p);
		}

		var chars:Dynamic = Reflect.field(j, 'characters');
		s.bf = readChar(chars, 'bf');
		s.dad = readChar(chars, 'dad');
		s.gf = readChar(chars, 'gf');
		return s;
	}

	static function readChar(chars:Dynamic, key:String):Null<StageChar>
	{
		var c:Dynamic = (chars != null) ? Reflect.field(chars, key) : null;
		if (c == null)
			return null;
		var r:StageChar = new StageChar();
		r.z = Std.int(Jx.flt(c, 'zIndex', 0));
		var pos:Array<Float> = Jx.pair(c, 'position');
		r.x = pos[0];
		r.y = pos[1];
		var cam:Array<Float> = Jx.pair(c, 'cameraOffsets');
		r.camX = cam[0];
		r.camY = cam[1];
		return r;
	}
}
