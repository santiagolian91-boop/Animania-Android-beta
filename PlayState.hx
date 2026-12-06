package ae.play;

import ae.Conductor;
import ae.FreeplayState;
import ae.Jx;
import ae.Paths;
import ae.PluginHost;
import ae.data.EventData;
import ae.data.NoteData;
import ae.data.VSliceCharacter;
import ae.data.VSliceSong;
import ae.data.VSliceStage;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;
import flixel.sound.FlxSound;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import mobile.Hitbox;
import mobile.MiddleScroll;
import mobile.MobileConfig;
import mobile.MobileControls;
import mobile.Pointers;

/** Una nota en pantalla (cabeza + cola si es sustain). */
class NoteSprite extends FlxSprite
{
	public var data:NoteData;
	public var lane:Int = 0;
	public var player:Bool = true;
	public var hit:Bool = false;
	public var missed:Bool = false;
	public var tail:FlxSprite = null;
	public var tailW:Float = 36;

	public function new(d:NoteData, size:Int, tint:Int, rot:Float)
	{
		super();
		data = d;
		lane = ((d.d % 4) + 4) % 4;
		player = d.d < 4;
		var g = Paths.image('engine/arrow.png');
		if (g != null)
		{
			loadGraphic(g);
			setGraphicSize(size, size);
			updateHitbox();
			angle = rot;
		}
		else
			makeGraphic(size, size, FlxColor.WHITE);
		color = tint;
		alpha = player ? 1 : 0.65;
		if (d.l > 0)
		{
			tailW = size * 0.34;
			tail = new FlxSprite();
			tail.makeGraphic(Std.int(tailW), 4, tint);
			tail.alpha = player ? 0.75 : 0.5;
			tail.antialiasing = true;
		}
	}
}

/**
 * Pantalla de juego. Lee canciones, personajes y escenarios en formato V-Slice tal cual,
 * con controles táctiles (hitbox) y middlescroll opcional.
 */
class PlayState extends FlxState
{
	public static var curSong:String = '';
	public static var curDiff:String = '';

	static inline var NOTE:Int = 112;
	static inline var PX_MS:Float = 0.45;
	static inline var WINDOW:Float = 160;
	static final ANGLES:Array<Float> = [0, -90, 90, 180];
	static final SCORES:Array<Int> = [350, 200, 100, 50];
	static final HEALTH:Array<Float> = [0.04, 0.025, 0.0, -0.03];
	static final ACC:Array<Float> = [1.0, 0.75, 0.5, 0.25];
	static final NAMES:Array<String> = ['SICK', 'GOOD', 'BAD', 'SHIT'];
	static final JCOLORS:Array<Int> = [0xFF66CCFF, 0xFF66FF66, 0xFFFFCC44, 0xFFFF6644];

	/** Público porque FlxTween lo anima (evento ZoomCamera). */
	public var defaultZoom:Float = 0.9;

	var song:VSliceSong;
	var camHUD:FlxCamera;
	var camCtl:FlxCamera;
	var controls:MobileControls;
	var inst:FlxSound;
	var vocalsP:Array<FlxSound> = [];
	var vocalsO:Array<FlxSound> = [];
	var bf:Actor;
	var dad:Actor;
	var gf:Actor;
	var stageZoom:Float = 0.9;
	var camPoint:FlxPoint = FlxPoint.get(640, 360);
	var focusChar:Int = 0;
	var focusOff:Array<Float> = [0, 0];
	var bopRate:Float = 4;
	var bopIntensity:Float = 1;
	var started:Bool = false;
	var ended:Bool = false;
	var dead:Bool = false;
	var paused:Bool = false;
	var pending:Array<NoteData> = [];
	var pIdx:Int = 0;
	var evIdx:Int = 0;
	var live:Array<NoteSprite> = [];
	var strums:Array<Array<FlxSprite>> = [[], []];
	var holding:Array<NoteSprite> = [null, null, null, null];
	var lastBeat:Int = -9999;
	var lastCount:Int = 99;
	var health:Float = 1;
	var score:Int = 0;
	var combo:Int = 0;
	var maxCombo:Int = 0;
	var misses:Int = 0;
	var hitCount:Int = 0;
	var accSum:Float = 0;
	var healthLeft:FlxSprite;
	var healthRight:FlxSprite;
	var healthY:Float = 0;
	var scoreText:FlxText;
	var judgeText:FlxText;
	var countText:FlxText;
	var overlayItems:Array<FlxSprite> = [];
	var optTexts:Array<FlxText> = [];
	var optActions:Array<Void->Void> = [];

	override public function create():Void
	{
		super.create();
		Paths.clearCache();
		MobileConfig.load();

		camHUD = new FlxCamera();
		camHUD.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(camHUD, false);
		camCtl = new FlxCamera();
		camCtl.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(camCtl, false);

		song = VSliceSong.load(curSong, curDiff);
		if (song == null)
		{
			showOverlay('No se pudo abrir "' + curSong + '"', ['Volver'], [exitToMenu]);
			return;
		}

		Conductor.setup(song.timeChanges);
		buildStage();
		buildStrums();
		buildHud();
		buildAudio();
		buildControls();

		pending = song.notes.copy();
		Conductor.songPosition = -Conductor.crochet * 5;
		FlxG.camera.zoom = defaultZoom;
		snapCamera();
		PluginHost.call('onPlayCreate', [this]);
	}

	// ------------------------------------------------------------------ construcción

	function buildStage():Void
	{
		var st:Null<VSliceStage> = VSliceStage.load(song.stageId);
		var items:Array<{z:Int, obj:FlxSprite}> = [];

		var bg:FlxSprite = new FlxSprite();
		bg.makeGraphic(1, 1, 0xFF1B1B2A);
		bg.scale.set(5000, 3500);
		bg.updateHitbox();
		bg.setPosition(-2000, -1500);
		add(bg);

		if (st != null)
		{
			stageZoom = st.cameraZoom;
			for (p in st.props)
			{
				var s:Null<FlxSprite> = makeProp(p);
				if (s != null)
					items.push({z: p.z, obj: s});
			}
		}
		defaultZoom = stageZoom;

		gf = makeActor(song.gfId, (st != null) ? st.gf : null, 550, 560, 0xFFAA66AA);
		dad = makeActor(song.opponentId, (st != null) ? st.dad : null, 300, 620, 0xFF66AA66);
		bf = makeActor(song.playerId, (st != null) ? st.bf : null, 900, 620, 0xFF6688CC);
		items.push({z: (st != null && st.gf != null) ? st.gf.z : 100, obj: gf});
		items.push({z: (st != null && st.dad != null) ? st.dad.z : 200, obj: dad});
		items.push({z: (st != null && st.bf != null) ? st.bf.z : 300, obj: bf});
		items.sort(function(a:{z:Int, obj:FlxSprite}, b:{z:Int, obj:FlxSprite}):Int return a.z - b.z);
		for (it in items)
			add(it.obj);
	}

	function makeActor(id:String, sc:Null<StageChar>, dx:Float, dy:Float, color:Int):Actor
	{
		var a:Actor = Actor.fromCharacter(VSliceCharacter.load(id), id, color);
		var px:Float = (sc != null) ? sc.x : dx;
		var py:Float = (sc != null) ? sc.y : dy;
		// En V-Slice la posición del escenario es el punto de los pies (centro, abajo).
		a.x = px - a.width / 2 + a.baseOffset[0];
		a.y = py - a.height + a.baseOffset[1];
		if (sc != null)
			a.camOffset = [a.camOffset[0] + sc.camX, a.camOffset[1] + sc.camY];
		return a;
	}

	function makeProp(p:StageProp):Null<FlxSprite>
	{
		var s:FlxSprite = new FlxSprite(p.x, p.y);
		if (p.asset.length > 0 && p.asset.charAt(0) == '#')
		{
			var col:Null<FlxColor> = FlxColor.fromString(p.asset);
			s.makeGraphic(1, 1, (col != null) ? col : FlxColor.WHITE);
		}
		else
		{
			var fr = (p.anims.length > 0) ? Paths.sparrowAny(p.asset) : null;
			if (fr != null)
			{
				s.frames = fr;
				for (a in p.anims)
				{
					if (a.indices.length > 0)
						s.animation.addByIndices(a.name, a.prefix, a.indices, '', a.fps, a.looped);
					else
						s.animation.addByPrefix(a.name, a.prefix, a.fps, a.looped);
				}
				var first:String = (p.startAnim != '') ? p.startAnim : p.anims[0].name;
				if (s.animation.exists(first))
					s.animation.play(first);
			}
			else
			{
				var g = Paths.imageAny(p.asset);
				if (g == null)
					return null;
				s.loadGraphic(g);
			}
		}
		s.scale.set(p.sx, p.sy);
		s.updateHitbox();
		s.setPosition(p.x, p.y);
		s.scrollFactor.set(p.scrollX, p.scrollY);
		s.alpha = p.alpha;
		s.angle = p.angle;
		s.flipX = p.flipX;
		s.flipY = p.flipY;
		s.antialiasing = true;
		return s;
	}

	function buildStrums():Void
	{
		var y:Float = MobileConfig.downScroll ? FlxG.height - NOTE - 40 : 50;
		for (side in 0...2)
		{
			for (lane in 0...4)
			{
				var s:FlxSprite = new FlxSprite();
				var g = Paths.image('engine/arrow.png');
				if (g != null)
				{
					s.loadGraphic(g);
					s.setGraphicSize(NOTE, NOTE);
					s.updateHitbox();
					s.angle = ANGLES[lane];
				}
				else
					s.makeGraphic(NOTE, NOTE, FlxColor.WHITE);
				s.color = Hitbox.LANE_COLORS[lane];
				s.alpha = 0.5;
				s.scrollFactor.set();
				s.cameras = [camHUD];
				var x:Float;
				if (MobileConfig.middleScroll)
					x = (side == 0) ? MiddleScroll.playerX(lane, NOTE) : MiddleScroll.opponentX(lane, NOTE);
				else
					x = (side == 0) ? FlxG.width / 2 + 60 + lane * NOTE : 60 + lane * NOTE;
				s.setPosition(x, y);
				if (side == 1 && MobileConfig.hideOpponent)
					s.visible = false;
				strums[side].push(s);
				add(s);
			}
		}
	}

	function hudRect(x:Float, y:Float, w:Float, h:Float, color:Int):FlxSprite
	{
		var s:FlxSprite = new FlxSprite();
		s.makeGraphic(1, 1, color);
		s.scale.set(w, h);
		s.updateHitbox();
		s.setPosition(x, y);
		s.scrollFactor.set();
		s.cameras = [camHUD];
		add(s);
		return s;
	}

	function hudText(y:Float, size:Int, color:Int):FlxText
	{
		var t:FlxText = new FlxText(0, y, FlxG.width, '', size);
		t.setFormat(null, size, color, CENTER);
		t.scrollFactor.set();
		t.cameras = [camHUD];
		add(t);
		return t;
	}

	function buildHud():Void
	{
		healthY = MobileConfig.downScroll ? 36 : FlxG.height - 56;
		hudRect(340, healthY, 600, 18, 0xFF000000);
		healthLeft = hudRect(342, healthY + 2, 296, 14, 0xFF66AA66);
		healthRight = hudRect(640, healthY + 2, 296, 14, 0xFF6688CC);
		scoreText = hudText(MobileConfig.downScroll ? 62 : FlxG.height - 34, 22, FlxColor.WHITE);
		judgeText = hudText(FlxG.height * 0.32, 44, FlxColor.WHITE);
		judgeText.alpha = 0;
		countText = hudText(FlxG.height * 0.28, 96, FlxColor.WHITE);
		countText.alpha = 0;
	}

	function buildAudio():Void
	{
		var s = Paths.sound('songs/' + song.id + '/Inst.ogg');
		if (s != null)
		{
			inst = new FlxSound().loadEmbedded(s);
			FlxG.sound.list.add(inst);
		}
		loadVocals(song.playerVocals, vocalsP);
		loadVocals(song.opponentVocals, vocalsO);
		if (vocalsP.length == 0 && vocalsO.length == 0)
		{
			var all = Paths.sound('songs/' + song.id + '/Voices.ogg');
			if (all != null)
			{
				var f:FlxSound = new FlxSound().loadEmbedded(all);
				FlxG.sound.list.add(f);
				vocalsP.push(f);
			}
		}
	}

	function loadVocals(ids:Array<String>, into:Array<FlxSound>):Void
	{
		for (id in ids)
		{
			var s = Paths.sound('songs/' + song.id + '/Voices-' + id + '.ogg');
			if (s != null)
			{
				var f:FlxSound = new FlxSound().loadEmbedded(s);
				FlxG.sound.list.add(f);
				into.push(f);
			}
		}
	}

	function buildControls():Void
	{
		controls = new MobileControls(camCtl);
		var centers:Array<Float> = [for (s in strums[0]) s.x + NOTE / 2];
		controls.addHitbox(centers, NOTE);
		var pause = controls.addPad('pause', 'ActionModes/P');
		var b = pause.button('buttonP');
		if (b != null)
			controls.hitbox.exclusions.push(new FlxRect(b.x, b.y, b.width, b.height));
		add(controls);
	}

	// ------------------------------------------------------------------ bucle

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (song == null)
		{
			updateOverlay();
			return;
		}

		if (controls.pad('pause').justPressed('buttonP'))
			togglePause();
		#if FLX_KEYBOARD
		if (FlxG.keys.justPressed.ESCAPE)
			togglePause();
		#end

		if (paused || dead || ended)
		{
			updateOverlay();
			return;
		}

		Conductor.songPosition += elapsed * 1000;
		if (!started)
		{
			countdown();
			if (Conductor.songPosition >= 0)
				startSong();
		}
		else
			resync();

		Conductor.update(Conductor.songPosition);
		beatLogic();
		spawnNotes();
		handleInput();
		updateNotes(elapsed);
		processEvents();
		updateCamera(elapsed);
		updateHud();
		checkEnd();
		PluginHost.call('onPlayUpdate', [this, elapsed]);
	}

	function countdown():Void
	{
		var n:Int = Math.ceil(-Conductor.songPosition / Conductor.crochet) - 1;
		if (n != lastCount && n <= 3 && n >= 0)
		{
			lastCount = n;
			countText.text = (n == 0) ? 'GO!' : Std.string(n);
			countText.alpha = 1;
			FlxTween.cancelTweensOf(countText);
			FlxTween.tween(countText, {alpha: 0}, Conductor.crochet / 1000 * 0.9);
		}
	}

	function startSong():Void
	{
		started = true;
		if (inst != null)
			inst.play(true);
		for (v in vocalsP)
			v.play(true);
		for (v in vocalsO)
			v.play(true);
	}

	/** Mantiene el tiempo del juego pegado al del audio. */
	function resync():Void
	{
		if (inst == null || !inst.playing)
			return;
		var t:Float = inst.time + song.instOffset;
		if (Math.abs(t - Conductor.songPosition) > 40)
			Conductor.songPosition = t;
		for (v in vocalsP.concat(vocalsO))
		{
			if (v.playing && Math.abs(v.time - inst.time) > 70)
				v.time = inst.time;
		}
	}

	function beatLogic():Void
	{
		var beat:Int = Math.floor(Conductor.beatAt(Conductor.songPosition));
		if (beat != lastBeat)
		{
			lastBeat = beat;
			onBeat(beat);
		}
	}

	function onBeat(beat:Int):Void
	{
		for (a in [bf, dad, gf])
		{
			var every:Int = Std.int(Math.max(1, Math.round(a.danceEvery)));
			if (!a.singing && beat % every == 0)
				a.dance();
		}
		var rate:Int = Std.int(bopRate);
		if (started && rate > 0 && beat > 0 && beat % rate == 0)
		{
			FlxG.camera.zoom += 0.015 * bopIntensity;
			camHUD.zoom += 0.03 * bopIntensity;
		}
		PluginHost.call('onPlayBeat', [this, beat]);
	}

	// ------------------------------------------------------------------ notas

	function spawnNotes():Void
	{
		var ahead:Float = (FlxG.height + 300) / (PX_MS * song.speed);
		while (pIdx < pending.length && pending[pIdx].t - Conductor.songPosition < ahead)
		{
			var d:NoteData = pending[pIdx];
			pIdx++;
			var lane:Int = ((d.d % 4) + 4) % 4;
			var n:NoteSprite = new NoteSprite(d, NOTE, Hitbox.LANE_COLORS[lane], ANGLES[lane]);
			n.cameras = [camHUD];
			n.scrollFactor.set();
			if (n.tail != null)
			{
				n.tail.cameras = [camHUD];
				n.tail.scrollFactor.set();
				add(n.tail);
			}
			add(n);
			live.push(n);
		}
	}

	function laneJustPressed(i:Int):Bool
	{
		var r:Bool = controls.hitbox != null && controls.hitbox.justPressed[i];
		#if FLX_KEYBOARD
		switch (i)
		{
			case 0:
				r = r || FlxG.keys.justPressed.D || FlxG.keys.justPressed.LEFT;
			case 1:
				r = r || FlxG.keys.justPressed.F || FlxG.keys.justPressed.DOWN;
			case 2:
				r = r || FlxG.keys.justPressed.J || FlxG.keys.justPressed.UP;
			default:
				r = r || FlxG.keys.justPressed.K || FlxG.keys.justPressed.RIGHT;
		}
		#end
		return r;
	}

	function laneHeld(i:Int):Bool
	{
		var r:Bool = controls.hitbox != null && controls.hitbox.pressed[i];
		#if FLX_KEYBOARD
		switch (i)
		{
			case 0:
				r = r || FlxG.keys.pressed.D || FlxG.keys.pressed.LEFT;
			case 1:
				r = r || FlxG.keys.pressed.F || FlxG.keys.pressed.DOWN;
			case 2:
				r = r || FlxG.keys.pressed.J || FlxG.keys.pressed.UP;
			default:
				r = r || FlxG.keys.pressed.K || FlxG.keys.pressed.RIGHT;
		}
		#end
		return r;
	}

	function handleInput():Void
	{
		for (lane in 0...4)
		{
			if (laneJustPressed(lane))
				onPress(lane);

			var held:Bool = laneHeld(lane);
			var st:FlxSprite = strums[0][lane];
			st.alpha = FlxMath.lerp(st.alpha, held ? 1.0 : 0.5, 0.4);

			var hn:NoteSprite = holding[lane];
			if (hn != null && !held)
			{
				holding[lane] = null;
				if (Conductor.songPosition < hn.data.t + hn.data.l - 120)
					dropHold(hn);
				else
				{
					score += 50;
					removeNote(hn);
				}
			}
		}
	}

	function onPress(lane:Int):Void
	{
		var best:NoteSprite = null;
		for (n in live)
		{
			if (!n.player || n.lane != lane || n.hit || n.missed)
				continue;
			if (Math.abs(n.data.t - Conductor.songPosition) <= WINDOW && (best == null || n.data.t < best.data.t))
				best = n;
		}
		strums[0][lane].alpha = 1;
		if (best != null)
			goodHit(best);
	}

	function judge(diffAbs:Float):Int
	{
		if (diffAbs <= 45)
			return 0;
		if (diffAbs <= 90)
			return 1;
		if (diffAbs <= 135)
			return 2;
		return 3;
	}

	function goodHit(n:NoteSprite):Void
	{
		var j:Int = judge(Math.abs(n.data.t - Conductor.songPosition));
		n.hit = true;
		combo++;
		if (combo > maxCombo)
			maxCombo = combo;
		score += SCORES[j];
		health = Math.min(2, health + HEALTH[j]);
		hitCount++;
		accSum += ACC[j];
		showJudge(NAMES[j] + ((combo > 1) ? '  x' + combo : ''), JCOLORS[j]);
		setVocals(vocalsP, 1);
		strums[0][n.lane].alpha = 1;
		bf.sing(n.lane);
		if (n.data.l > 0)
			holding[n.lane] = n;
		else
			removeNote(n);
	}

	function noteMiss(n:NoteSprite):Void
	{
		n.missed = true;
		combo = 0;
		misses++;
		health = Math.max(0, health - 0.08);
		score -= 10;
		setVocals(vocalsP, 0);
		bf.sing(n.lane, true);
		n.alpha = 0.35;
		if (n.tail != null)
			n.tail.alpha = 0.2;
		showJudge('MISS', 0xFFFF4444);
		if (health <= 0)
			gameOver();
	}

	function dropHold(n:NoteSprite):Void
	{
		n.hit = false;
		n.missed = true;
		combo = 0;
		misses++;
		health = Math.max(0, health - 0.04);
		setVocals(vocalsP, 0);
		if (n.tail != null)
			n.tail.alpha = 0.2;
		showJudge('MISS', 0xFFFF4444);
		if (health <= 0)
			gameOver();
	}

	function updateNotes(elapsed:Float):Void
	{
		var pos:Float = Conductor.songPosition;
		for (n in live.copy())
		{
			var strum:FlxSprite = strums[n.player ? 0 : 1][n.lane];
			if (!n.player)
			{
				if (!n.hit && pos >= n.data.t)
				{
					n.hit = true;
					dad.sing(n.lane);
					setVocals(vocalsO, 1);
					strum.alpha = 1;
					if (n.data.l <= 0)
					{
						removeNote(n);
						continue;
					}
				}
				if (n.hit)
				{
					strum.alpha = 1;
					dad.keepSinging();
					if (pos >= n.data.t + n.data.l)
					{
						removeNote(n);
						continue;
					}
				}
			}
			else if (holding[n.lane] == n)
			{
				bf.keepSinging();
				health = Math.min(2, health + 0.05 * elapsed);
				if (pos >= n.data.t + n.data.l)
				{
					holding[n.lane] = null;
					score += 50;
					removeNote(n);
					continue;
				}
			}
			else if (!n.hit && !n.missed && pos - n.data.t > WINDOW)
				noteMiss(n);

			if (dead)
				return;
			placeNote(n, strum);
			if (n.missed && pos - (n.data.t + n.data.l) > 700)
				removeNote(n);
		}
		for (lane in 0...4)
		{
			var o:FlxSprite = strums[1][lane];
			o.alpha = FlxMath.lerp(o.alpha, 0.5, 0.2);
		}
	}

	function placeNote(n:NoteSprite, strum:FlxSprite):Void
	{
		var dir:Float = MobileConfig.downScroll ? -1 : 1;
		var pxMs:Float = PX_MS * song.speed;
		var yHead:Float = strum.y + (n.data.t - Conductor.songPosition) * pxMs * dir;
		var hidden:Bool = !n.player && MobileConfig.hideOpponent;
		n.x = strum.x;
		n.y = yHead;
		n.visible = !n.hit && !hidden;
		if (n.tail != null)
		{
			var startY:Float;
			var lenPx:Float;
			if (n.hit)
			{
				startY = strum.y + NOTE / 2;
				lenPx = Math.max(1, (n.data.t + n.data.l - Conductor.songPosition) * pxMs);
			}
			else
			{
				startY = yHead + NOTE / 2;
				lenPx = Math.max(1, n.data.l * pxMs);
			}
			n.tail.setGraphicSize(Std.int(n.tailW), Std.int(lenPx));
			n.tail.updateHitbox();
			n.tail.x = n.x + (NOTE - n.tailW) / 2;
			n.tail.y = (dir > 0) ? startY : startY - lenPx;
			n.tail.visible = !hidden;
		}
	}

	function removeNote(n:NoteSprite):Void
	{
		live.remove(n);
		if (n.tail != null)
		{
			remove(n.tail, true);
			n.tail.destroy();
		}
		remove(n, true);
		n.destroy();
	}

	// ------------------------------------------------------------------ eventos y cámara

	function processEvents():Void
	{
		while (evIdx < song.events.length && song.events[evIdx].t <= Conductor.songPosition)
		{
			runEvent(song.events[evIdx]);
			evIdx++;
		}
	}

	function runEvent(e:EventData):Void
	{
		var v:Dynamic = e.v;
		switch (e.e)
		{
			case 'FocusCamera':
				focusChar = Std.int(Jx.flt(v, 'char', 0));
				if (focusChar < 0 || focusChar > 2)
					focusChar = 0;
				focusOff = [Jx.flt(v, 'x', 0), Jx.flt(v, 'y', 0)];
				if (Jx.str(v, 'ease', '') == 'INSTANT')
					snapCamera();
			case 'ZoomCamera':
				var z:Float = Jx.flt(v, 'zoom', 1);
				var target:Float = (Jx.str(v, 'mode', 'stage') == 'direct') ? z : z * stageZoom;
				var secs:Float = Jx.flt(v, 'duration', 4) * Conductor.stepCrochet / 1000;
				FlxTween.cancelTweensOf(this, ['defaultZoom']);
				FlxTween.tween(this, {defaultZoom: target}, Math.max(0.01, secs), {ease: easeByName(Jx.str(v, 'ease', 'linear') + Jx.str(v, 'easeDir', ''))});
			case 'AddCameraZoom':
				FlxG.camera.zoom += Jx.flt(v, 'gameZoom', 0.015);
				camHUD.zoom += Jx.flt(v, 'hudZoom', 0.03);
			case 'SetCameraBop':
				bopRate = Jx.flt(v, 'rate', 4);
				bopIntensity = Jx.flt(v, 'intensity', 1);
			case 'PlayAnimation':
				var who:String = Jx.str(v, 'target', 'dad').toLowerCase();
				var a:Actor = (who == 'boyfriend' || who == 'bf' || who == 'player') ? bf : ((who == 'girlfriend' || who == 'gf') ? gf : dad);
				a.playSpecial(Jx.str(v, 'anim'), Jx.bool(v, 'force', true));
			default:
				// evento todavía sin soporte: se ignora
		}
		PluginHost.call('onPlayEvent', [this, e.e, v]);
	}

	function easeByName(n:String):Float->Float
	{
		return switch (n)
		{
			case 'quadIn': FlxEase.quadIn;
			case 'quadOut': FlxEase.quadOut;
			case 'quadInOut': FlxEase.quadInOut;
			case 'cubeIn': FlxEase.cubeIn;
			case 'cubeOut': FlxEase.cubeOut;
			case 'cubeInOut': FlxEase.cubeInOut;
			case 'quartIn': FlxEase.quartIn;
			case 'quartOut': FlxEase.quartOut;
			case 'quartInOut': FlxEase.quartInOut;
			case 'quintIn': FlxEase.quintIn;
			case 'quintOut': FlxEase.quintOut;
			case 'quintInOut': FlxEase.quintInOut;
			case 'sineIn': FlxEase.sineIn;
			case 'sineOut': FlxEase.sineOut;
			case 'sineInOut': FlxEase.sineInOut;
			case 'expoIn': FlxEase.expoIn;
			case 'expoOut': FlxEase.expoOut;
			case 'expoInOut': FlxEase.expoInOut;
			case 'smoothStepIn': FlxEase.smoothStepIn;
			case 'smoothStepOut': FlxEase.smoothStepOut;
			case 'smoothStepInOut': FlxEase.smoothStepInOut;
			default: FlxEase.linear;
		}
	}

	function focusTarget():Array<Float>
	{
		var a:Actor = (focusChar == 1) ? dad : ((focusChar == 2) ? gf : bf);
		return [a.x + a.width / 2 + a.camOffset[0] + focusOff[0], a.y + a.height / 2 + a.camOffset[1] + focusOff[1]];
	}

	function snapCamera():Void
	{
		var p:Array<Float> = focusTarget();
		camPoint.set(p[0], p[1]);
		FlxG.camera.focusOn(camPoint);
	}

	function updateCamera(elapsed:Float):Void
	{
		var p:Array<Float> = focusTarget();
		var k:Float = 1 - Math.exp(-elapsed * 4);
		camPoint.x += (p[0] - camPoint.x) * k;
		camPoint.y += (p[1] - camPoint.y) * k;
		FlxG.camera.focusOn(camPoint);
		var z:Float = 1 - Math.exp(-elapsed * 5);
		FlxG.camera.zoom += (defaultZoom - FlxG.camera.zoom) * z;
		camHUD.zoom += (1 - camHUD.zoom) * z;
	}

	// ------------------------------------------------------------------ HUD, fin y pausa

	function updateHud():Void
	{
		var total:Float = 596;
		var pw:Float = Math.max(0.01, total * (health / 2));
		var ow:Float = Math.max(0.01, total - pw);
		healthRight.scale.set(pw, 14);
		healthRight.updateHitbox();
		healthRight.setPosition(342 + total - pw, healthY + 2);
		healthLeft.scale.set(ow, 14);
		healthLeft.updateHitbox();
		healthLeft.setPosition(342, healthY + 2);
		scoreText.text = 'Puntaje: ' + score + '   Combo: ' + combo + '   Fallos: ' + misses + '   ' + Std.int(accuracy()) + '%';
	}

	function accuracy():Float
	{
		var total:Int = hitCount + misses;
		return (total == 0) ? 100 : accSum / total * 100;
	}

	function showJudge(text:String, color:Int):Void
	{
		judgeText.text = text;
		judgeText.color = color;
		judgeText.alpha = 1;
		FlxTween.cancelTweensOf(judgeText);
		FlxTween.tween(judgeText, {alpha: 0}, 0.5, {startDelay: 0.3});
	}

	function setVocals(list:Array<FlxSound>, vol:Float):Void
	{
		for (s in list)
			s.volume = vol;
	}

	function checkEnd():Void
	{
		if (!started || ended)
			return;
		var lastT:Float = 0;
		if (song.notes.length > 0)
		{
			var ln:NoteData = song.notes[song.notes.length - 1];
			lastT = ln.t + ln.l;
		}
		var len:Float = (inst != null) ? inst.length : lastT + 4000;
		if (Conductor.songPosition >= len - 50 || (inst != null && !inst.playing && Conductor.songPosition > 2000))
			endSong();
	}

	function endSong():Void
	{
		ended = true;
		stopAudio();
		controls.hitbox.enabled = false;
		showOverlay('RESULTADOS\nPuntaje: ' + score + '\nCombo maximo: ' + maxCombo + '\nFallos: ' + misses + '\nPrecision: ' + Std.int(accuracy()) + '%', ['Reintentar', 'Volver'],
			[restart, exitToMenu]);
	}

	function gameOver():Void
	{
		if (dead)
			return;
		dead = true;
		stopAudio();
		controls.hitbox.enabled = false;
		showOverlay('GAME OVER', ['Reintentar', 'Volver'], [restart, exitToMenu]);
	}

	function togglePause():Void
	{
		if (dead || ended)
			return;
		if (!paused)
		{
			paused = true;
			pauseAudio(true);
			controls.hitbox.enabled = false;
			showOverlay('PAUSA', ['Reanudar', 'Reiniciar', 'Salir'], [togglePause, restart, exitToMenu]);
		}
		else
		{
			paused = false;
			closeOverlay();
			pauseAudio(false);
			controls.hitbox.enabled = true;
		}
	}

	function pauseAudio(p:Bool):Void
	{
		if (!started)
			return;
		var all:Array<FlxSound> = vocalsP.concat(vocalsO);
		if (inst != null)
			all.push(inst);
		for (s in all)
		{
			if (p)
				s.pause();
			else
				s.resume();
		}
	}

	function stopAudio():Void
	{
		var all:Array<FlxSound> = vocalsP.concat(vocalsO);
		if (inst != null)
			all.push(inst);
		for (s in all)
			s.stop();
	}

	function restart():Void
	{
		stopAudio();
		FlxG.switchState(new PlayState());
	}

	function exitToMenu():Void
	{
		stopAudio();
		FlxG.switchState(new FreeplayState());
	}

	// ------------------------------------------------------------------ ventanas (pausa, resultados...)

	function showOverlay(title:String, options:Array<String>, actions:Array<Void->Void>):Void
	{
		closeOverlay();
		var dim:FlxSprite = new FlxSprite();
		dim.makeGraphic(1, 1, 0xB0000000);
		dim.scale.set(FlxG.width, FlxG.height);
		dim.updateHitbox();
		dim.setPosition(0, 0);
		dim.scrollFactor.set();
		dim.cameras = [camCtl];
		add(dim);
		overlayItems.push(dim);

		var t:FlxText = new FlxText(0, 90, FlxG.width, title, 40);
		t.setFormat(null, 40, FlxColor.WHITE, CENTER);
		t.scrollFactor.set();
		t.cameras = [camCtl];
		add(t);
		overlayItems.push(t);

		var base:Float = (title.indexOf('\n') >= 0) ? 400 : 270;
		for (i in 0...options.length)
		{
			var o:FlxText = new FlxText(0, base + i * 90, FlxG.width, options[i], 38);
			o.setFormat(null, 38, FlxColor.YELLOW, CENTER);
			o.scrollFactor.set();
			o.cameras = [camCtl];
			add(o);
			optTexts.push(o);
			optActions.push(actions[i]);
		}
	}

	function closeOverlay():Void
	{
		for (s in overlayItems)
		{
			remove(s, true);
			s.destroy();
		}
		for (o in optTexts)
		{
			remove(o, true);
			o.destroy();
		}
		overlayItems = [];
		optTexts = [];
		optActions = [];
	}

	function updateOverlay():Void
	{
		if (optTexts.length == 0)
			return;
		for (p in Pointers.active())
		{
			if (!p.justPressed)
				continue;
			for (i in 0...optTexts.length)
			{
				var t:FlxText = optTexts[i];
				if (p.y >= t.y && p.y < t.y + 70)
				{
					var act:Void->Void = optActions[i];
					act();
					return;
				}
			}
		}
	}

	override public function destroy():Void
	{
		PluginHost.call('onPlayDestroy', [this]);
		super.destroy();
	}
}
