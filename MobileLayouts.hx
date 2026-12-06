package mobile;

/**
 * Nombres de layouts y diseños del hitbox. Son strings simples para poder
 * guardarlos tal cual en el save.
 */
class MobileLayouts
{
	/** 4 columnas de pantalla completa (el hitbox clásico de Psych). */
	public static inline var STANDARD:String = 'STANDARD';

	/** 4 zonas centradas bajo las flechas, al estilo FNF Mobile. Necesita middlescroll. */
	public static inline var ARROWS:String = 'ARROWS';

	/** 4 columnas solo en la mitad inferior de la pantalla. */
	public static inline var BOTTOM:String = 'BOTTOM';

	public static inline var DESIGN_HIDDEN:String = 'HIDDEN';
	public static inline var DESIGN_GRADIENT:String = 'GRADIENT';
	public static inline var DESIGN_FLAT:String = 'FLAT';

	public static final LAYOUTS:Array<String> = [STANDARD, ARROWS, BOTTOM];
	public static final DESIGNS:Array<String> = [DESIGN_GRADIENT, DESIGN_FLAT, DESIGN_HIDDEN];

	/** Siguiente elemento de la lista (da la vuelta al llegar al final). */
	public static function next(list:Array<String>, current:String):String
	{
		var i:Int = list.indexOf(current);
		return list[(i + 1) % list.length];
	}
}
