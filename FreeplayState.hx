package ae;

import ae.data.SongInfo;
import ae.data.VSliceSong;
import ae.play.PlayState;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxState;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import mobile.MobileConfig;
import mobile.MobileControls;
import mobile.Pointers;

/** Menú principal: lista las canciones que encuentra en la carpeta de contenido de Animania. */
class FreeplayState extends FlxState
{
	static inline var VISIBLE:Int = 7;
	static var lastSel:Int = 0;

	var infos:Array<SongInfo> = [];
	var rows:Array<FlxText> = [];
	var sel:Int = 0;
	var top:Int = 0;
	var diffIdx:Int = 0;
	var title:FlxText;
	var status:FlxText;
	var detail:FlxText;
	var hint:FlxText;
	var overlayCam:FlxCamera;
	var controls:MobileControls;

	override public function create():Void
	{
		super.create();
		Paths.clearCache();
		MobileConfig.load();
		FlxG.camera.bgColor = 0xFF12121C;

		overlayCam = new FlxCamera();
		overlayCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(overlayCam, false);

		scan();
		sel = Std.int(Math.min(lastSel, Math.max(0, infos.length - 1)));

		title = new FlxText(40, 22, 0, 'ANIMANIA ENGINE', 40);
		add(title);
		status = new FlxText(40, 78, 1200, '', 18);
		add(status);
		for (i in 0...VISIBLE)
		{
			var r:FlxText = new FlxText(430, 130 + i * 62, 560, '', 32);
			rows.push(r);
			add(r);
		}
		detail = new FlxText(430, 130 + VISIBLE * 62 + 8, 560, '', 20);
		add(detail);
		hint = new FlxText(430, 660, 560, 'A: jugar   X: ajustes   Izq/Der: dificultad', 18);
		add(hint);

		if (infos.length == 0)
			status.text = 'No se encontro contenido. Copia el CONTENIDO de la carpeta assets de Animania en:\n' + Paths.contentRoot;
		else
			status.text = 'Contenido: ' + Paths.contentRoot + '   |   Plugins cargados: ' + PluginHost.loaded;

		controls = new MobileControls(overlayCam);
		controls.addPad('dpad', 'DPadModes/LEFT_FULL');
		controls.addPad('actions', 'ActionModes/A_B_X_Y');
		add(controls);

		refresh();
		PluginHost.call('onFreeplayCreate', [this]);
	}

	function scan():Void
	{
		infos = [];
		for (dir in Paths.listDir('data/songs'))
		{
			var info:Null<SongInfo> = VSliceSong.info(dir);
			if (info != null)
				infos.push(info);
		}
		infos.sort(function(a:SongInfo, b:SongInfo):Int return a.name < b.name ? -1 : (a.name > b.name ? 1 : 0));
	}

	function refresh():Void
	{
		top = Std.int(Math.max(0, Math.min(sel - Std.int(VISIBLE / 2), infos.length - VISIBLE)));
		for (i in 0...VISIBLE)
		{
			var idx:Int = top + i;
			var r:FlxText = rows[i];
			if (idx < infos.length)
			{
				r.visible = true;
				r.text = infos[idx].name;
				r.color = (idx == sel) ? FlxColor.YELLOW : FlxColor.WHITE;
			}
			else
				r.visible = false;
		}
		if (infos.length > 0)
		{
			var inf:SongInfo = infos[sel];
			diffIdx = Std.int(Math.max(0, Math.min(diffIdx, inf.diffs.length - 1)));
			detail.text = inf.artist + '   |   Dificultad: ' + inf.diffs[diffIdx].toUpperCase() + '  (' + (diffIdx + 1) + '/' + inf.diffs.length + ')';
		}
		else
			detail.text = '';
	}

	function move(d:Int):Void
	{
		sel = (sel + d + infos.length) % infos.length;
		diffIdx = 0;
		refresh();
	}

	function changeDiff(d:Int):Void
	{
		var n:Int = infos[sel].diffs.length;
		diffIdx = (diffIdx + d + n) % n;
		refresh();
	}

	function play():Void
	{
		var inf:SongInfo = infos[sel];
		lastSel = sel;
		PlayState.curSong = inf.id;
		PlayState.curDiff = inf.diffs[diffIdx];
		FlxG.switchState(new PlayState());
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		var dpad = controls.pad('dpad');
		var act = controls.pad('actions');

		if (act.justPressed('buttonX'))
		{
			FlxG.switchState(new SettingsState());
			return;
		}

		if (infos.length > 0)
		{
			if (dpad.justPressed('buttonUp'))
				move(-1);
			if (dpad.justPressed('buttonDown'))
				move(1);
			if (dpad.justPressed('buttonLeft'))
				changeDiff(-1);
			if (dpad.justPressed('buttonRight'))
				changeDiff(1);
			#if FLX_KEYBOARD
			if (FlxG.keys.justPressed.UP)
				move(-1);
			if (FlxG.keys.justPressed.DOWN)
				move(1);
			if (FlxG.keys.justPressed.LEFT)
				changeDiff(-1);
			if (FlxG.keys.justPressed.RIGHT)
				changeDiff(1);
			if (FlxG.keys.justPressed.ENTER)
			{
				play();
				return;
			}
			#end
			if (act.justPressed('buttonA'))
			{
				play();
				return;
			}

			for (p in Pointers.active())
			{
				if (!p.justPressed)
					continue;
				for (i in 0...VISIBLE)
				{
					var r:FlxText = rows[i];
					if (r.visible && p.x >= r.x && p.x < r.x + r.fieldWidth && p.y >= r.y && p.y < r.y + 56)
					{
						var idx:Int = top + i;
						if (idx == sel)
						{
							play();
							return;
						}
						sel = idx;
						diffIdx = 0;
						refresh();
					}
				}
			}
		}
		PluginHost.call('onFreeplayUpdate', [this, elapsed]);
	}
}
