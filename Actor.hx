package ae.play;

import ae.Conductor;
import ae.Paths;
import ae.data.VSliceCharacter;
import flixel.FlxSprite;

/** Personaje del juego: se arma desde un personaje de V-Slice; si falta algo queda un marcador de color. */
class Actor extends FlxSprite
{
	public var animOffsets:Map<String, Array<Float>> = new Map<String, Array<Float>>();
	public var danceEvery:Float = 1;
	public var singTime:Float = 8;
	public var camOffset:Array<Float> = [0, 0];
	public var baseOffset:Array<Float> = [0, 0];
	public var label:String = '';
	public var placeholder(default, null):Bool = false;
	public var singing(default, null):Bool = false;

	var holdMs:Float = 0;
	var danceToggle:Bool = false;
	var tint:Int = 0xFF888888;

	public function new(x:Float = 0, y:Float = 0)
	{
		super(x, y);
		antialiasing = true;
	}

	public static function fromCharacter(c:Null<VSliceCharacter>, fallbackName:String, color:Int):Actor
	{
		var a:Actor = new Actor();
		a.label = fallbackName;
		a.tint = color;
		if (c == null)
		{
			a.makePlaceholder();
			return a;
		}
		a.label = c.id;
		a.danceEvery = c.danceEvery;
		a.singTime = c.singTime;
		a.camOffset = c.cameraOffsets.copy();
		a.baseOffset = c.offsets.copy();
		var ok:Bool = false;
		if (c.renderType == 'sparrow' || c.renderType == 'packer' || c.renderType == 'multisparrow')
			ok = a.loadSparrow(c);
		if (!ok)
			a.makePlaceholder();
		return a;
	}

	function loadSparrow(c:VSliceCharacter):Bool
	{
		var fr = Paths.sparrowAny(c.assetPath);
		if (fr == null)
			return false;
		frames = fr;
		for (an in c.animations)
		{
			if (an.indices.length > 0)
				animation.addByIndices(an.name, an.prefix, an.indices, '', an.fps, an.looped);
			else
				animation.addByPrefix(an.name, an.prefix, an.fps, an.looped);
			animOffsets.set(an.name, an.offsets);
		}
		scale.set(c.scale, c.scale);
		flipX = c.flipX;
		updateHitbox();
		if (animation.exists('idle'))
			playAnim('idle', true);
		return true;
	}

	function makePlaceholder():Void
	{
		placeholder = true;
		makeGraphic(220, 340, tint);
		alpha = 0.6;
		updateHitbox();
	}

	public function playAnim(name:String, force:Bool = true):Void
	{
		if (placeholder)
		{
			if (name.indexOf('sing') == 0)
				scale.set(1.06, 0.96);
			else
				scale.set(1, 1);
			return;
		}
		if (!animation.exists(name))
			return;
		animation.play(name, force);
		var o:Array<Float> = animOffsets.get(name);
		if (o != null)
			offset.set(o[0], o[1]);
	}

	public function dance():Void
	{
		if (!placeholder && animation.exists('danceLeft') && animation.exists('danceRight'))
		{
			danceToggle = !danceToggle;
			playAnim(danceToggle ? 'danceRight' : 'danceLeft', true);
		}
		else
			playAnim('idle', true);
		singing = false;
	}

	public function sing(lane:Int, miss:Bool = false):Void
	{
		var dirs:Array<String> = ['LEFT', 'DOWN', 'UP', 'RIGHT'];
		var n:String = 'sing' + dirs[lane] + (miss ? 'miss' : '');
		if (!placeholder && !animation.exists(n))
			n = 'sing' + dirs[lane];
		playAnim(n, true);
		singing = true;
		holdMs = singTime * Conductor.stepCrochet;
	}

	/** Mantiene la pose de cantar mientras se sostiene una nota larga. */
	public function keepSinging():Void
	{
		if (singing)
			holdMs = singTime * Conductor.stepCrochet;
	}

	/** Animación especial (evento PlayAnimation): bloquea el idle hasta que termina. */
	public function playSpecial(name:String, force:Bool = true):Void
	{
		if (!placeholder && !animation.exists(name))
			return;
		playAnim(name, force);
		singing = true;
		var ms:Float = 1000;
		if (!placeholder && animation.curAnim != null && animation.curAnim.frameRate > 0)
			ms = animation.curAnim.numFrames / animation.curAnim.frameRate * 1000;
		holdMs = ms;
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (singing)
		{
			holdMs -= elapsed * 1000;
			if (holdMs <= 0)
				dance();
		}
	}
}
