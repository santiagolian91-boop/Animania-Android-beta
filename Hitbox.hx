package mobile;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.math.FlxRect;
import openfl.display.BitmapData;

/**
 * Hitbox de 4 carriles. Cada carril es una zona rectangular de la pantalla:
 * cualquier dedo dentro de la zona cuenta como "tecla pulsada" de ese carril.
 */
class Hitbox extends FlxTypedGroup<FlxSprite>
{
	public static inline var LANES:Int = 4;

	/** Colores clásicos: izquierda, abajo, arriba, derecha. */
	public static final LANE_COLORS:Array<Int> = [0xFFC24B99, 0xFF00FFFF, 0xFF12FA05, 0xFFF9393F];

	public var pressed:Array<Bool> = [false, false, false, false];
	public var justPressed:Array<Bool> = [false, false, false, false];
	public var justReleased:Array<Bool> = [false, false, false, false];

	/** Añade aquí funciones para conectar el hitbox con tu motor (lane = 0..3). */
	public var onLaneDown:Array<Int->Void> = [];
	public var onLaneUp:Array<Int->Void> = [];

	/** Zonas de pantalla que NO cuentan para el hitbox (p. ej. el botón de pausa). */
	public var exclusions:Array<FlxRect> = [];

	/** Si es false se ignoran todos los toques (menú de pausa abierto, etc.). */
	public var enabled:Bool = true;

	public var zones(default, null):Array<FlxRect> = [];

	var glows:Array<FlxSprite> = [];
	var layout:String;
	var design:String;
	var maxAlpha:Float;

	/**
	 * @param layout       MobileLayouts.STANDARD / ARROWS / BOTTOM
	 * @param design       MobileLayouts.DESIGN_GRADIENT / FLAT / HIDDEN
	 * @param alpha        opacidad máxima del color al pulsar (0..1)
	 * @param strumCenters (solo ARROWS) X del centro de cada flecha del jugador
	 * @param laneWidth    (solo ARROWS) ancho de cada zona; si se solapan gana el carril de menor número
	 */
	public function new(layout:String, design:String, alpha:Float, ?strumCenters:Array<Float>, ?laneWidth:Float)
	{
		super();
		this.layout = layout;
		this.design = design;
		this.maxAlpha = alpha;
		buildZones(strumCenters, laneWidth);
		buildVisuals();
	}

	function buildZones(strumCenters:Null<Array<Float>>, laneWidth:Null<Float>):Void
	{
		var w:Float = FlxG.width;
		var h:Float = FlxG.height;

		if (layout == MobileLayouts.ARROWS)
		{
			var lw:Float = (laneWidth != null && laneWidth > 0) ? laneWidth : 140;
			var top:Float = h * 0.45;
			for (i in 0...LANES)
			{
				var cx:Float = (strumCenters != null && strumCenters.length >= LANES) ? strumCenters[i] : (w - LANES * lw) / 2 + lw * (i + 0.5);
				zones.push(new FlxRect(cx - lw / 2, top, lw, h - top));
			}
		}
		else if (layout == MobileLayouts.BOTTOM)
		{
			for (i in 0...LANES)
				zones.push(new FlxRect(i * w / LANES, h * 0.5, w / LANES, h * 0.5));
		}
		else
		{
			for (i in 0...LANES)
				zones.push(new FlxRect(i * w / LANES, 0, w / LANES, h));
		}
	}

	function buildVisuals():Void
	{
		if (design == MobileLayouts.DESIGN_HIDDEN)
			return;

		for (i in 0...LANES)
		{
			var z:FlxRect = zones[i];
			var s:FlxSprite = new FlxSprite(z.x, z.y);
			if (design == MobileLayouts.DESIGN_FLAT)
			{
				s.makeGraphic(Std.int(z.width), Std.int(z.height), LANE_COLORS[i]);
			}
			else
			{
				s.loadGraphic(gradient(LANE_COLORS[i]));
				s.setGraphicSize(Std.int(z.width), Std.int(z.height));
				s.updateHitbox();
				s.setPosition(z.x, z.y);
			}
			s.scrollFactor.set();
			s.antialiasing = true;
			s.alpha = 0;
			glows.push(s);
			add(s);
		}
	}

	/** Degradado vertical de 1 px de ancho (transparente arriba, color abajo); se estira al tamaño de la zona. */
	static function gradient(color:Int):FlxGraphic
	{
		var key:String = 'mobile_hitbox_gradient_' + StringTools.hex(color, 8);
		var cached:FlxGraphic = FlxG.bitmap.get(key);
		if (cached != null)
			return cached;

		var bmd:BitmapData = new BitmapData(1, 128, true, 0x00000000);
		for (y in 0...128)
		{
			var t:Float = y / 127;
			var a:Int = Std.int(255 * t * t);
			bmd.setPixel32(0, y, (a << 24) | (color & 0xFFFFFF));
		}
		return FlxG.bitmap.add(bmd, false, key);
	}

	/** Se llama una vez por frame (lo hace MobileControls). */
	public function poll(pointers:Array<PointerInfo>):Void
	{
		var src:Array<PointerInfo> = enabled ? pointers : [];
		for (i in 0...LANES)
		{
			var z:FlxRect = zones[i];
			var now:Bool = false;
			for (p in src)
			{
				if (isExcluded(p))
					continue;
				if (p.x >= z.x && p.x < z.x + z.width && p.y >= z.y && p.y < z.y + z.height)
				{
					now = true;
					break;
				}
			}

			justPressed[i] = now && !pressed[i];
			justReleased[i] = !now && pressed[i];
			pressed[i] = now;

			if (justPressed[i])
			{
				MobileConfig.haptic();
				for (f in onLaneDown)
					f(i);
			}
			if (justReleased[i])
			{
				for (f in onLaneUp)
					f(i);
			}
		}
	}

	function isExcluded(p:PointerInfo):Bool
	{
		for (r in exclusions)
		{
			if (p.x >= r.x && p.x < r.x + r.width && p.y >= r.y && p.y < r.y + r.height)
				return true;
		}
		return false;
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		var k:Float = FlxMath.bound(elapsed * 18, 0, 1);
		for (i in 0...glows.length)
		{
			var target:Float = pressed[i] ? maxAlpha : maxAlpha * 0.15;
			glows[i].alpha = FlxMath.lerp(glows[i].alpha, target, k);
		}
	}
}
