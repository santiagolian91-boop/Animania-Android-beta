package ae;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxState;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import mobile.MobileConfig;
import mobile.MobileControls;
import mobile.MobileLayouts;
import mobile.Pointers;

typedef SettingItem =
{
	var text:FlxText;
	var label:Void->String;
	var action:Void->Void;
}

/** Ajustes de los controles táctiles (layout del hitbox, middlescroll, downscroll...). */
class SettingsState extends FlxState
{
	var items:Array<SettingItem> = [];
	var index:Int = 0;
	var overlayCam:FlxCamera;
	var controls:MobileControls;

	override public function create():Void
	{
		super.create();
		MobileConfig.load();
		FlxG.camera.bgColor = 0xFF12121C;
		overlayCam = new FlxCamera();
		overlayCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(overlayCam, false);

		add(new FlxText(40, 22, 0, 'AJUSTES DE CONTROLES', 40));
		add(new FlxText(430, 84, 560, 'Toca una opcion, o usa el pad (A elige, B vuelve)', 18));

		addItem(() -> 'PRESET TIPO FNF MOBILE', () -> MobileConfig.presetFnfMobile());
		addItem(() -> 'LAYOUT: ' + MobileConfig.layout, () -> MobileConfig.layout = MobileLayouts.next(MobileLayouts.LAYOUTS, MobileConfig.layout));
		addItem(() -> 'DISENO HITBOX: ' + MobileConfig.design, () -> MobileConfig.design = MobileLayouts.next(MobileLayouts.DESIGNS, MobileConfig.design));
		addItem(() -> 'OPACIDAD HITBOX: ' + Std.int(MobileConfig.hitboxAlpha * 100) + '%', () ->
		{
			MobileConfig.hitboxAlpha += 0.15;
			if (MobileConfig.hitboxAlpha > 1.0)
				MobileConfig.hitboxAlpha = 0.1;
		});
		addItem(() -> 'MIDDLESCROLL: ' + (MobileConfig.middleScroll ? 'SI' : 'NO') + (MobileConfig.layout == MobileLayouts.ARROWS ? ' (lo exige ARROWS)' : ''), () ->
		{
			if (MobileConfig.layout != MobileLayouts.ARROWS)
				MobileConfig.middleScroll = !MobileConfig.middleScroll;
		});
		addItem(() -> 'DOWNSCROLL: ' + (MobileConfig.downScroll ? 'SI' : 'NO'), () -> MobileConfig.downScroll = !MobileConfig.downScroll);
		addItem(() -> 'FLECHAS DEL RIVAL: ' + (MobileConfig.hideOpponent ? 'OCULTAS' : 'VISIBLES'), () -> MobileConfig.hideOpponent = !MobileConfig.hideOpponent);
		addItem(() -> 'VIBRACION: ' + (MobileConfig.vibration ? 'SI' : 'NO'), () -> MobileConfig.vibration = !MobileConfig.vibration);
		addItem(() -> 'VOLVER', () -> back());

		controls = new MobileControls(overlayCam);
		controls.addPad('dpad', 'DPadModes/LEFT_FULL');
		controls.addPad('actions', 'ActionModes/A_B');
		add(controls);
		refresh();
	}

	function addItem(label:Void->String, action:Void->Void):Void
	{
		var t:FlxText = new FlxText(430, 130 + items.length * 52, 560, label(), 26);
		add(t);
		items.push({text: t, label: label, action: action});
	}

	function refresh():Void
	{
		for (i in 0...items.length)
		{
			items[i].text.text = items[i].label();
			items[i].text.color = (i == index) ? FlxColor.YELLOW : FlxColor.WHITE;
		}
	}

	function choose(i:Int):Void
	{
		index = i;
		items[i].action();
		MobileConfig.normalize();
		MobileConfig.flush();
		refresh();
	}

	function back():Void
	{
		MobileConfig.normalize();
		MobileConfig.flush();
		FlxG.switchState(new FreeplayState());
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		var dpad = controls.pad('dpad');
		var act = controls.pad('actions');

		var move:Int = 0;
		if (dpad.justPressed('buttonUp'))
			move = -1;
		if (dpad.justPressed('buttonDown'))
			move = 1;
		#if FLX_KEYBOARD
		if (FlxG.keys.justPressed.UP)
			move = -1;
		if (FlxG.keys.justPressed.DOWN)
			move = 1;
		#end
		if (move != 0)
		{
			index = (index + move + items.length) % items.length;
			refresh();
		}

		var accept:Bool = act.justPressed('buttonA');
		#if FLX_KEYBOARD
		accept = accept || FlxG.keys.justPressed.ENTER;
		#end
		if (accept)
		{
			choose(index);
			return;
		}
		if (act.justPressed('buttonB'))
		{
			back();
			return;
		}

		for (p in Pointers.active())
		{
			if (!p.justPressed)
				continue;
			for (i in 0...items.length)
			{
				var t:FlxText = items[i].text;
				if (p.x >= t.x && p.x < t.x + t.fieldWidth && p.y >= t.y && p.y < t.y + 46)
				{
					choose(i);
					return;
				}
			}
		}
	}
}
