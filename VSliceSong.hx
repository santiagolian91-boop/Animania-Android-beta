package ae.data;

/** Canción en formato V-Slice: data/songs/<id>/<id>-metadata.json + <id>-chart.json. */
class VSliceSong
{
	public var id:String = '';
	public var diff:String = '';
	public var name:String = '';
	public var artist:String = '';
	public var timeChanges:Array<Dynamic> = [];
	public var notes:Array<NoteData> = [];
	public var events:Array<EventData> = [];
	public var speed:Float = 1;
	public var playerId:String = 'bf';
	public var opponentId:String = 'dad';
	public var gfId:String = 'gf';
	public var stageId:String = 'mainStage';
	public var playerVocals:Array<String> = [];
	public var opponentVocals:Array<String> = [];
	public var instOffset:Float = 0;

	public function new() {}

	static function metaPath(id:String):String
	{
		return 'data/songs/' + id + '/' + id + '-metadata.json';
	}

	static function chartPath(id:String):String
	{
		return 'data/songs/' + id + '/' + id + '-chart.json';
	}

	/** Datos mínimos para el menú (nombre, artista y dificultades). */
	public static function info(id:String):Null<SongInfo>
	{
		var meta:Dynamic = Jx.parse(Paths.text(metaPath(id)));
		var chart:Dynamic = Jx.parse(Paths.text(chartPath(id)));
		if (meta == null || chart == null || !Jx.has(chart, 'notes'))
			return null;
		var diffs:Array<String> = Reflect.fields(Reflect.field(chart, 'notes'));
		return {id: id, name: Jx.str(meta, 'songName', id), artist: Jx.str(meta, 'artist', ''), diffs: diffs};
	}

	public static function load(id:String, diff:String):Null<VSliceSong>
	{
		var meta:Dynamic = Jx.parse(Paths.text(metaPath(id)));
		var chart:Dynamic = Jx.parse(Paths.text(chartPath(id)));
		if (meta == null || chart == null)
			return null;
		var allNotes:Dynamic = Reflect.field(chart, 'notes');
		if (allNotes == null || !Reflect.hasField(allNotes, diff))
			return null;

		var s:VSliceSong = new VSliceSong();
		s.id = id;
		s.diff = diff;
		s.name = Jx.str(meta, 'songName', id);
		s.artist = Jx.str(meta, 'artist', '');
		s.timeChanges = Jx.arr(meta, 'timeChanges');

		var play:Dynamic = Reflect.field(meta, 'playData');
		var chars:Dynamic = (play != null) ? Reflect.field(play, 'characters') : null;
		s.playerId = Jx.str(chars, 'player', 'bf');
		s.opponentId = Jx.str(chars, 'opponent', 'dad');
		s.gfId = Jx.str(chars, 'girlfriend', 'gf');
		s.stageId = Jx.str(play, 'stage', 'mainStage');
		for (v in Jx.arr(chars, 'playerVocals'))
			s.playerVocals.push(Std.string(v));
		for (v in Jx.arr(chars, 'opponentVocals'))
			s.opponentVocals.push(Std.string(v));
		if (s.playerVocals.length == 0)
			s.playerVocals.push(s.playerId);
		if (s.opponentVocals.length == 0)
			s.opponentVocals.push(s.opponentId);

		var offs:Dynamic = Reflect.field(meta, 'offsets');
		s.instOffset = Jx.flt(offs, 'instrumental', 0);

		var spd:Dynamic = Reflect.field(chart, 'scrollSpeed');
		s.speed = Jx.flt(spd, diff, Jx.flt(spd, 'default', 1));

		var raw:Array<Dynamic> = Reflect.field(allNotes, diff);
		for (n in raw)
			s.notes.push({t: Jx.flt(n, 't'), d: Std.int(Jx.flt(n, 'd')), l: Jx.flt(n, 'l'), k: Jx.str(n, 'k')});
		s.notes.sort(function(a:NoteData, b:NoteData):Int return a.t < b.t ? -1 : (a.t > b.t ? 1 : 0));

		for (e in Jx.arr(chart, 'events'))
			s.events.push({t: Jx.flt(e, 't'), e: Jx.str(e, 'e'), v: Reflect.field(e, 'v')});
		s.events.sort(function(a:EventData, b:EventData):Int return a.t < b.t ? -1 : (a.t > b.t ? 1 : 0));
		return s;
	}
}
