package mobile;

import flixel.math.FlxMath;
import flixel.util.FlxSave;

/**
 * Preferencias de los controles táctiles. Se guardan solas en el save del juego.
 *
 * Regla importante: el layout ARROWS solo funciona bien con las flechas en el
 * centro, así que `normalize()` activa el middlescroll automáticamente.
 */
class MobileConfig
{
	public static var layout:String = MobileLayouts.STANDARD;
	public static var design:String = MobileLayouts.DESIGN_GRADIENT;
	public static var hitboxAlpha:Float = 0.45;
	public static var padAlpha:Float = 0.7;
	public static var middleScroll:Bool = false;
	public static var downScroll:Bool = false;
	public static var hideOpponent:Bool = false;
	public static var vibration:Bool = true;
	public static var vibrationMs:Int = 20;

	static var save:FlxSave;

	public static function load():Void
	{
		save = new FlxSave();
		save.bind('animania_mobile_controls', 'animania');
		var d:Dynamic = save.data;
		layout = str(d.layout, layout);
		design = str(d.design, design);
		hitboxAlpha = num(d.hitboxAlpha, hitboxAlpha);
		padAlpha = num(d.padAlpha, padAlpha);
		middleScroll = bool(d.middleScroll, middleScroll);
		downScroll = bool(d.downScroll, downScroll);
		hideOpponent = bool(d.hideOpponent, hideOpponent);
		vibration = bool(d.vibration, vibration);
		vibrationMs = Std.int(num(d.vibrationMs, vibrationMs));
		normalize();
	}

	public static function flush():Void
	{
		if (save == null)
			return;
		var d:Dynamic = save.data;
		d.layout = layout;
		d.design = design;
		d.hitboxAlpha = hitboxAlpha;
		d.padAlpha = padAlpha;
		d.middleScroll = middleScroll;
		d.downScroll = downScroll;
		d.hideOpponent = hideOpponent;
		d.vibration = vibration;
		d.vibrationMs = vibrationMs;
		save.flush();
	}

	/** Deja los valores coherentes entre sí. Llámalo después de cambiar cualquier opción. */
	public static function normalize():Void
	{
		if (MobileLayouts.LAYOUTS.indexOf(layout) < 0)
			layout = MobileLayouts.STANDARD;
		if (MobileLayouts.DESIGNS.indexOf(design) < 0)
			design = MobileLayouts.DESIGN_GRADIENT;
		hitboxAlpha = FlxMath.bound(hitboxAlpha, 0.05, 1);
		padAlpha = FlxMath.bound(padAlpha, 0.1, 1);
		vibrationMs = Std.int(FlxMath.bound(vibrationMs, 5, 100));

		// ARROWS pone las zonas bajo las flechas centradas: sin middlescroll no tiene sentido.
		if (layout == MobileLayouts.ARROWS)
			middleScroll = true;
	}

	/**
	 * Combinación recomendada para jugar "tipo FNF Mobile":
	 * ARROWS + middlescroll + downscroll + hitbox oculto + sin flechas del rival.
	 */
	public static function presetFnfMobile():Void
	{
		layout = MobileLayouts.ARROWS;
		design = MobileLayouts.DESIGN_HIDDEN;
		middleScroll = true;
		downScroll = true;
		hideOpponent = true;
		normalize();
	}

	/** Vibración corta al tocar (solo en móvil y si está activada). */
	public static function haptic():Void
	{
		#if mobile
		if (vibration)
			lime.ui.Haptic.vibrate(0, vibrationMs);
		#end
	}

	static inline function str(v:Dynamic, def:String):String
	{
		return (v == null) ? def : Std.string(v);
	}

	static inline function num(v:Dynamic, def:Float):Float
	{
		return (v == null) ? def : cast v;
	}

	static inline function bool(v:Dynamic, def:Bool):Bool
	{
		return (v == null) ? def : (v == true);
	}
}
