package folio.text;

/**
	How List & Label breaks a text into lines, and which blanks of it are printed. Measured
	on List & Label's own PDFs of texts made for it, 2026-12-29.
**/
class Lines {
	/**
		The least part of their room letters are set in: a word too long for its line has them
		closer together, down to this, before it runs over. 0.885 to 0.906 over two fonts and
		eight sizes.
	**/
	public static inline final CLOSEST = 0.89;

	/**
		The text as it is printed. A tab is a blank and "¶" a new line, and a new line that ends the
		text begins none. With `optimize`, a layout's `SpaceOptimization`, blanks at the ends of each
		line go and several together are one.
	**/
	public static function tidy(text:String, optimize:Bool):String {
		var plain = StringTools.replace(StringTools.replace(text, "\t", " "), "¶", "\n");
		if (StringTools.endsWith(plain, "\n")) {
			plain = plain.substr(0, plain.length - 1);
		}
		if (!optimize) {
			return plain;
		}
		final several = ~/  +/g;
		return [for (line in plain.split("\n")) several.replace(StringTools.trim(line), " ")].join("\n");
	}

	/** Whether a text of a text object takes no line at all: a new line alone takes one. **/
	public static function nothing(text:String, optimize:Bool):Bool {
		return text == "" || optimize && text.indexOf("\n") < 0 && StringTools.trim(text) == "";
	}

	/**
		A text's lines: broken where it says so, and at blanks to fit `room`. The blanks where a
		line is broken are not printed, those a line of the text begins with are. A word that
		fits no line stands in one by itself, or with `force` is broken at the last letter that fits.
		`runs` is told of each line whether the text runs on from it into the next.
	**/
	public static function broken(text:String, room:Float, width:String->Float, force:Bool, ?runs:Array<Bool>):Array<String> {
		final out = [];
		function ended() {
			while (runs != null && runs.length < out.length) {
				runs.push(runs.length < out.length - 1);
			}
		}
		for (whole in text.split("\n")) {
			if (width(whole) <= room) {
				out.push(whole);
				ended();
				continue;
			}
			var line = "";
			var gap = "";
			var begun = false;
			for (word in whole.split(" ")) {
				if (word == "") {
					gap += " ";
					continue;
				}
				final longer = line + gap + word;
				if (begun && width(longer) > room) {
					out.push(line);
					line = word;
				} else {
					line = longer;
				}
				begun = true;
				gap = " ";
				while (force && line.length > 1 && width(line) > room) {
					var fits = line.length - 1;
					while (fits > 1 && width(line.substr(0, fits)) > room) {
						fits--;
					}
					out.push(line.substr(0, fits));
					line = line.substr(fits);
				}
			}
			out.push(line);
			ended();
		}
		return out;
	}

	/** How close together the letters of a line of a natural width are set for a room: 1 as they are. **/
	public static function closeness(natural:Float, room:Float):Float {
		return natural <= room || natural <= 0 ? 1.0 : Math.max(CLOSEST, room / natural);
	}
}

/** What becomes of a line longer than its room: a layout's `LineWrap`. **/
enum abstract Fit(Int) from Int {
	/** One line, cut off at the end of the room. **/
	var Cut = 0;

	/** Broken at blanks. **/
	var Wrap = 1;

	/** One line, its letters as narrow as it takes. **/
	var Narrow = 3;

	/** Broken at blanks, in letters small enough for the longest word. **/
	var Small = 4;
}
