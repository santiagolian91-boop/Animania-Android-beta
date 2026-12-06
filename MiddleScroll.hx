package mobile;

import flixel.FlxG;
import flixel.FlxSprite;

/**
 * Utilidades de middlescroll: flechas del jugador centradas y las del rival
 * repartidas a los lados (dos a cada lado, como en Psych) o escondidas.
 */
class MiddleScroll
{
	/** X de la flecha `lane` (0..3) del JUGADOR con middlescroll: las 4 flechas centradas. */
	public static function playerX(lane:Int, noteSize:Float, ?screenWidth:Float):Float
	{
		var w:Float = (screenWidth == null) ? FlxG.width : screenWidth;
		return (w - noteSize * 4) / 2 + lane * noteSize;
	}

	/** X de la flecha `lane` (0..3) del RIVAL con middlescroll: dos a la izquierda y dos a la derecha. */
	public static function opponentX(lane:Int, noteSize:Float, ?screenWidth:Float, margin:Float = 40):Float
	{
		var w:Float = (screenWidth == null) ? FlxG.width : screenWidth;
		return (lane < 2) ? margin + lane * noteSize : w - margin - (4 - lane) * noteSize;
	}

	/** Coloca las flechas de ambos lados. Solo cambia X y `visible`; la Y la decides tú (downscroll). */
	public static function apply(player:Array<FlxSprite>, opponent:Array<FlxSprite>, noteSize:Float, hideOpponent:Bool = false, ?screenWidth:Float):Void
	{
		for (i in 0...player.length)
			player[i].x = playerX(i, noteSize, screenWidth);

		for (i in 0...opponent.length)
		{
			opponent[i].x = opponentX(i, noteSize, screenWidth);
			opponent[i].visible = !hideOpponent;
		}
	}
}
