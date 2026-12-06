package mobile;

import flixel.FlxSprite;

/** Botón táctil rectangular. El estado se actualiza una vez por frame con `poll()`. */
class TouchButton extends FlxSprite
{
	public var id:String;
	public var pressed(default, null):Bool = false;
	public var justPressed(default, null):Bool = false;
	public var justReleased(default, null):Bool = false;
	public var baseAlpha:Float = 0.7;
	public var onDown:Array<Void->Void> = [];
	public var onUp:Array<Void->Void> = [];

	public function new(id:String, x:Float, y:Float)
	{
		super(x, y);
		this.id = id;
		scrollFactor.set();
		moves = false;
	}

	public function poll(pointers:Array<PointerInfo>):Void
	{
		var now:Bool = false;
		for (p in pointers)
		{
			if (p.x >= x && p.x < x + width && p.y >= y && p.y < y + height)
			{
				now = true;
				break;
			}
		}
		justPressed = now && !pressed;
		justReleased = !now && pressed;
		pressed = now;

		if (justPressed)
		{
			MobileConfig.haptic();
			for (f in onDown)
				f();
		}
		if (justReleased)
		{
			for (f in onUp)
				f();
		}
		alpha = pressed ? Math.min(1, baseAlpha + 0.3) : baseAlpha;
	}
}
