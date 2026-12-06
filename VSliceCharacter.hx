package ae.data;

/** Personaje en formato V-Slice: data/characters/<id>.json. */
class VSliceCharacter
{
	public var id:String = '';
	public var renderType:String = 'sparrow';
	public var assetPath:String = '';
	public var scale:Float = 1;
	public var flipX:Bool = false;
	public var offsets:Array<Float> = [0, 0];
	public var cameraOffsets:Array<Float> = [0, 0];
	public var singTime:Float = 8;
	public var danceEvery:Float = 1;
	public var animations:Array<AnimDef> = [];

	public function new() {}

	public static function load(id:String):Null<VSliceCharacter>
	{
		var j:Dynamic = Jx.parse(Paths.text('data/characters/' + id + '.json'));
		if (j == null)
			return null;
		var c:VSliceCharacter = new VSliceCharacter();
		c.id = id;
		c.renderType = Jx.str(j, 'renderType', 'sparrow').toLowerCase();
		c.assetPath = Jx.str(j, 'assetPath', '');
		c.scale = Jx.flt(j, 'scale', 1);
		c.flipX = Jx.bool(j, 'flipX', false);
		c.offsets = Jx.pair(j, 'offsets');
		c.cameraOffsets = Jx.pair(j, 'cameraOffsets');
		c.singTime = Jx.flt(j, 'singTime', 8);
		c.danceEvery = Jx.flt(j, 'danceEvery', 1);
		for (a in Jx.arr(j, 'animations'))
			c.animations.push(AnimDef.fromJson(a));
		return c;
	}
}
