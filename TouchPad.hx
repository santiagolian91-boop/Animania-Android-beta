package mobile;

import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
import haxe.Json;

/**
 * Grupo de botones táctiles (D-Pad, botones de acción, pausa...) cargado desde un
 * JSON con el mismo formato que usan Psych Engine y P-Slice:
 *
 *   { "buttons": [ { "button": "buttonA", "graphic": "a", "x": 1140, "y": 596, "color": "0xFFE53935" } ] }
 *
 * Opcionalmente cada botón acepta "size" (por defecto 124 px).
 */
class TouchPad extends FlxTypedGroup<FlxSprite>
{
	public static inline var BUTTON_SIZE:Int = 124;

	public var buttons(default, null):Map<String, TouchButton> = new Map<String, TouchButton>();

	public function new()
	{
		super();
	}

	/** @param path ruta sin extensión relativa a la carpeta mobile, p. ej. "DPadModes/LEFT_FULL" */
	public function loadMode(path:String, alpha:Float):Void
	{
		var txt:Null<String> = MobileControls.loadText(path + '.json');
		if (txt == null)
		{
			trace('TouchPad: no se encontró ' + path + '.json');
			return;
		}

		var data:Dynamic = null;
		try
		{
			data = Json.parse(txt);
		}
		catch (e:Dynamic)
		{
			trace('TouchPad: JSON inválido en ' + path + ': ' + e);
			return;
		}

		var list:Array<Dynamic> = data.buttons;
		if (list == null)
			return;

		for (b in list)
		{
			var id:String = b.button;
			var graphic:String = b.graphic;
			var size:Int = (b.size != null) ? Std.int(b.size) : BUTTON_SIZE;

			var btn:TouchButton = new TouchButton(id, b.x, b.y);
			btn.loadGraphic(MobileControls.loadGraphic('touchpad/' + graphic.toUpperCase()));
			btn.setGraphicSize(size, size);
			btn.updateHitbox();
			btn.setPosition(b.x, b.y);
			btn.color = parseColor(Std.string(b.color));
			btn.baseAlpha = alpha;
			btn.alpha = alpha;
			buttons.set(id, btn);
			add(btn);
		}
	}

	public inline function button(id:String):Null<TouchButton>
	{
		return buttons.get(id);
	}

	public function pressed(id:String):Bool
	{
		var b:Null<TouchButton> = buttons.get(id);
		return b != null && b.pressed;
	}

	public function justPressed(id:String):Bool
	{
		var b:Null<TouchButton> = buttons.get(id);
		return b != null && b.justPressed;
	}

	public function justReleased(id:String):Bool
	{
		var b:Null<TouchButton> = buttons.get(id);
		return b != null && b.justReleased;
	}

	/** Se llama una vez por frame (lo hace MobileControls). Si el pad está oculto no recibe toques. */
	public function poll(pointers:Array<PointerInfo>):Void
	{
		var src:Array<PointerInfo> = visible ? pointers : [];
		for (b in buttons)
			b.poll(src);
	}

	/** Acepta "0xAARRGGBB", "0xRRGGBB" o "#RRGGBB". Sin canal alfa se asume opaco. */
	static function parseColor(s:String):Int
	{
		var h:String = StringTools.trim(s);
		if (StringTools.startsWith(h, '0x') || StringTools.startsWith(h, '0X'))
			h = h.substr(2);
		else if (StringTools.startsWith(h, '#'))
			h = h.substr(1);

		var v:Int = 0;
		for (i in 0...h.length)
		{
			var c:Int = h.charCodeAt(i);
			var d:Int = -1;
			if (c >= 48 && c <= 57)
				d = c - 48;
			else if (c >= 65 && c <= 70)
				d = c - 55;
			else if (c >= 97 && c <= 102)
				d = c - 87;
			if (d < 0)
				return 0xFFFFFFFF;
			v = (v << 4) | d;
		}
		if (h.length <= 6)
			v |= 0xFF000000;
		return v;
	}
}
