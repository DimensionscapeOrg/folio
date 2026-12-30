package folio.font;

import folio.font.Widths.Measures;

/**
	A font in the place of one that is not installed, taking the room that one would: every
	letter is as wide as the missing font's, where `Widths` knows it, so a text breaks into
	the same lines and ends at the same place. The letters are the font's own, each in the
	middle of its room, and drawn narrower only where they would touch the next one.

	`narrowed` gives it less room still, for a text that would not fit otherwise.
**/
class StandIn extends TrueType {
	/** The family it stands in for. **/
	public final wanted:String;

	/** The installed font, which is what a document embeds. **/
	final real:TrueType;

	final measures:Null<Measures>;
	final advanceOf:Map<Int, Int>;

	/** The part of its room each letter is given. **/
	final part:Float;

	/** The least room between two letters' outlines. **/
	static inline final APART = 0.04;

	/** The most a letter is widened to fill its room: more, and its stems look bold. **/
	static inline final WIDEST = 1.25;

	/**
		The most a letter is moved, right or left, to the middle of its room. A reader of the PDF takes a gap
		for a space, some of them from a twentieth of the size, and a search then misses the word.
	**/
	static inline final MOVED = 0.025;

	public function new(real:TrueType, wanted:String, bold:Bool, italic:Bool, part = 1.0) {
		super(real.bytes);
		this.real = real;
		this.wanted = wanted;
		this.part = part;
		final known = Widths.of(wanted, bold, italic);
		measures = known == null ? null : known.measures;
		advanceOf = known == null ? new Map() : known.advance;
		if (known != null) {
			final m = known.measures;
			ascent = own(m.ascent);
			descent = own(m.descent);
			underlinePosition = own(m.underlinePosition);
			underlineThickness = own(m.underlineThickness);
		}
		wantedBold = bold;
		wantedItalic = italic;
	}

	final wantedBold:Bool;
	final wantedItalic:Bool;

	/** The same with each letter in this part of its room. **/
	public function narrowed(part:Float):StandIn {
		return new StandIn(real, wanted, wantedBold, wantedItalic, this.part * part);
	}

	override function get_source():TrueType {
		return real;
	}

	inline function own(units:Int):Int {
		return Math.round(units * unitsPerEm / 2048);
	}

	/** As far as the missing font does, where that is known. **/
	override public function reach(dots:Int):{above:Int, below:Int} {
		if (measures == null) {
			return real.reach(dots);
		}
		final more = (s:String) -> dots < 8 || dots - 8 >= s.length ? 0 : s.charCodeAt(dots - 8) - "d".code;
		return {
			above: Math.round(dots * measures.ascent / 2048) + more(measures.heights.above),
			below: Math.round(-dots * measures.descent / 2048) + more(measures.heights.below)
		};
	}

	/** Whether it has the missing font's widths. Without them its letters keep their own. **/
	public function knows():Bool {
		return measures != null;
	}

	/** Whether its text is drawn as the installed font's own is. **/
	public function plain():Bool {
		return measures == null && part == 1.0;
	}

	/** Whether `other` stands in for the same font, with the same letters, however narrow. **/
	public function same(other:StandIn):Bool {
		return other.real == real && other.wanted == wanted && other.wantedBold == wantedBold && other.wantedItalic == wantedItalic;
	}

	/** The room a character takes in the missing font, in parts of the size. **/
	function full(codePoint:Int):Float {
		final units = advanceOf.get(codePoint);
		return units == null ? advance(glyph(codePoint)) / unitsPerEm : units / 2048;
	}

	override public function dotsOf(codePoint:Int, em:Int):Int {
		return Math.round(full(codePoint) * em);
	}

	/** How wide a glyph is drawn, against its own width, to be in a room of `given`. **/
	function stretched(g:Int, given:Float):Float {
		final wide = advance(g) / unitsPerEm;
		final outline = bounds(g);
		if (outline == null || wide <= 0) {
			return 1.0;
		}
		final inked = (outline.right - outline.left) / unitsPerEm;
		if (given >= wide) {
			return Math.min(WIDEST, given / wide);
		}
		// As wide as it is while its outline is in the room, and it need not be moved further than it may be.
		return Math.max(given / wide, Math.min(1, Math.min((given - APART) / inked, (given + 2 * MOVED) / wide)));
	}

	/**
		A character's width as a document has to say it, in parts of the size and before it is stretched:
		with the room it is given, so that who reads the document sees no gap beside a narrow letter.
	**/
	public function told(codePoint:Int):Float {
		final given = full(codePoint);
		return given / stretched(glyph(codePoint), given);
	}

	override public function width(text:String, size:Float):Float {
		return part * super.width(text, size);
	}

	/** Where each letter of a text is drawn, in parts of the size from its start, and how wide against its own width. **/
	public function placed(text:String, size:Float):Array<PlacedGlyph> {
		final em = TrueType.dots(size);
		final out:Array<PlacedGlyph> = [];
		var x = 0.0;
		for (c in TrueType.codePoints(text)) {
			final g = glyph(c);
			final given = part * dotsOf(c, em) * TrueType.DOT / size;
			final stretch = stretched(g, given);
			out.push({codePoint: c, x: x + Math.max(-MOVED, Math.min(MOVED, (given - advance(g) / unitsPerEm * stretch) / 2)), stretch: stretch});
			x += given;
		}
		return out;
	}
}

typedef PlacedGlyph = {
	final codePoint:Int;
	final x:Float;
	final stretch:Float;
}
