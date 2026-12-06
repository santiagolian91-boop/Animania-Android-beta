package mobile;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.system.FlxAssets.FlxGraphicAsset;
import flixel.util.FlxColor;
import openfl.utils.Assets;

/**
 * Gestor de controles táctiles. Crea el hitbox y los pads, los dibuja en una cámara
 * superpuesta (no les afectan los zooms del juego) y lee los toques ANTES de que el
 * estado se actualice, para que la entrada tenga cero frames de retraso.
 *
 * Uso mínimo:
 *
 *   var mc = new MobileControls();
 *   mc.addHitbox(centrosDeLasFlechas, anchoDeCarril);
 *   mc.hitbox.onLaneDown.push(function(lane) miMotor.pulsar(lane));
 *   mc.hitbox.onLaneUp.push(function(lane) miMotor.soltar(lane));
 *   add(mc);
 */
class MobileControls extends FlxGroup
{
	// ---- Puntos de integración: cámbialos si tu motor tiene su propio sistema de rutas ----

	/** Carpeta donde viven DPadModes/, ActionModes/ e images/. */
	public static var assetRoot:String = 'assets/mobile';

	/** Devuelve el texto de un archivo relativo a assetRoot (o null si no existe). */
	public static var loadText:String->Null<String> = defaultLoadText;

	/** Devuelve el gráfico de un botón; `path` es p. ej. "touchpad/UP". */
	public static var loadGraphic:String->FlxGraphicAsset = defaultLoadGraphic;

	public var hitbox(default, null):Hitbox;
	public var pads(default, null):Map<String, TouchPad> = new Map<String, TouchPad>();
	public var overlay(default, null):FlxCamera;

	/** Pon false mientras haya un substate/menú encima para que los toques no se cuelen. */
	public var enabled:Bool = true;

	var ownsCamera:Bool = false;

	/** @param camera cámara donde dibujar; si es null se crea una transparente solo para los controles */
	public function new(?camera:FlxCamera)
	{
		super();
		if (camera == null)
		{
			overlay = new FlxCamera();
			overlay.bgColor = FlxColor.TRANSPARENT;
			FlxG.cameras.add(overlay, false);
			ownsCamera = true;
		}
		else
		{
			overlay = camera;
		}
		FlxG.signals.preUpdate.add(pollInput);
	}

	/** Crea el hitbox con la configuración guardada en MobileConfig. */
	public function addHitbox(?strumCenters:Array<Float>, ?laneWidth:Float):Hitbox
	{
		MobileConfig.normalize();
		hitbox = new Hitbox(MobileConfig.layout, MobileConfig.design, MobileConfig.hitboxAlpha, strumCenters, laneWidth);
		assignCamera(hitbox);
		add(hitbox);
		return hitbox;
	}

	/** Crea un pad a partir de un JSON, p. ej. addPad('dpad', 'DPadModes/LEFT_FULL'). */
	public function addPad(name:String, modePath:String):TouchPad
	{
		var pad:TouchPad = new TouchPad();
		pad.loadMode(modePath, MobileConfig.padAlpha);
		assignCamera(pad);
		pads.set(name, pad);
		add(pad);
		return pad;
	}

	public inline function pad(name:String):Null<TouchPad>
	{
		return pads.get(name);
	}

	function assignCamera(g:FlxTypedGroup<FlxSprite>):Void
	{
		g.cameras = [overlay];
		for (m in g.members)
		{
			if (m != null)
				m.cameras = [overlay];
		}
	}

	function pollInput():Void
	{
		if (!enabled || !exists || !active)
			return;

		var pts:Array<PointerInfo> = Pointers.active();
		if (hitbox != null)
			hitbox.poll(pts);
		for (p in pads)
			p.poll(pts);
	}

	override public function destroy():Void
	{
		FlxG.signals.preUpdate.remove(pollInput);
		if (ownsCamera && overlay != null)
			FlxG.cameras.remove(overlay, true);
		hitbox = null;
		pads.clear();
		super.destroy();
	}

	static function defaultLoadText(path:String):Null<String>
	{
		var full:String = assetRoot + '/' + path;
		return Assets.exists(full) ? Assets.getText(full) : null;
	}

	static function defaultLoadGraphic(path:String):FlxGraphicAsset
	{
		return assetRoot + '/images/' + path + '.png';
	}
}
