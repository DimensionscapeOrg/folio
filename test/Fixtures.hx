import haxe.io.Path;
import sys.FileSystem;

class Fixtures {
	static var counter = 0;

	/** Tests run from the repository root. **/
	public static function path(name:String):String {
		return 'test/fixtures/$name';
	}

	public static function text(name:String):String {
		return sys.io.File.getContent(path(name));
	}

	/** The one font the tests draw with: the first of Liberation Sans, DejaVu Sans and Arial that this computer has. **/
	public static function font():String {
		var found:Null<String> = null;
		function look(name:String, at:String, deep:Int) {
			if (found != null || deep > 4 || !FileSystem.exists(at)) {
				return;
			}
			for (n in FileSystem.readDirectory(at)) {
				final p = '$at/$n';
				if (n.toLowerCase() == name) {
					found = p;
				} else if (FileSystem.isDirectory(p)) {
					look(name, p, deep + 1);
				}
			}
		}
		for (name in ["liberationsans-regular.ttf", "dejavusans.ttf", "arial.ttf"]) {
			for (at in folio.font.FontLibrary.systemDirs()) {
				look(name, at, 0);
			}
		}
		if (found == null) {
			throw "no font to test with";
		}
		return found;
	}

	static var one:Null<folio.font.FontLibrary> = null;

	/** The fonts of a computer that has that one and no other. **/
	public static function library():folio.font.FontLibrary {
		if (one == null) {
			final dir = scratch();
			sys.io.File.copy(font(), '$dir/one.ttf');
			one = new folio.font.FontLibrary([dir]);
		}
		return one;
	}

	/** The lines of text on a page as a reader of the document finds them, all in this one font. **/
	public static function lines(page:folio.pdf.PdfPage, font:folio.font.TrueType):Array<Line> {
		final letterOf = [for (c in 32...127) font.glyph(c) => String.fromCharCode(c)];
		// A stand-in tells the document how wide its letters are.
		final other = Std.downcast(font, folio.font.StandIn);
		final widthOf = [for (c in 32...127) font.glyph(c) => other == null ? font.advance(font.glyph(c)) / font.unitsPerEm : other.told(c)];
		final found = [];
		var clipped = false;
		for (l in page.operators().split("\n")) {
			final at = ~/^BT .*? \/F1 ([0-9.]+) Tf ([0-9.-]+) ([0-9.-]+) Td (.*) ET$/;
			if (l.indexOf(" re W n") > 0) {
				clipped = true;
			} else if (l == "Q") {
				clipped = false;
			}
			if (!at.match(l)) {
				continue;
			}
			final size = Std.parseFloat(at.matched(1));
			var shown = at.matched(4);
			var s = "";
			var wide = 0.0;
			var scale = 1.0;
			// Letters, how far to go back after them, and the part of their width from here on.
			final piece = ~/<([0-9A-F]+)>|(-?[0-9.]+) Tz|(-?[0-9.]+)/;
			while (piece.match(shown)) {
				if (piece.matched(1) != null) {
					final hex = piece.matched(1);
					for (i in 0...hex.length >> 2) {
						final g = Std.parseInt("0x" + hex.substr(i * 4, 4));
						s += letterOf.get(g);
						wide += widthOf.get(g) * size * scale;
					}
				} else if (piece.matched(2) != null) {
					scale = Std.parseFloat(piece.matched(2)) / 100;
				} else {
					wide -= Std.parseFloat(piece.matched(3)) / 1000 * size * scale;
				}
				shown = piece.matchedRight();
			}
			final x = Std.parseFloat(at.matched(2));
			found.push({text: s, x: x, y: page.height - Std.parseFloat(at.matched(3)), end: x + wide, size: size, clipped: clipped});
		}
		return found;
	}

	/** A fresh, empty directory under bin/test-scratch. **/
	public static function scratch():String {
		final dir = 'bin/test-scratch/${counter++}';
		if (FileSystem.exists(dir)) {
			for (f in FileSystem.readDirectory(dir)) {
				FileSystem.deleteFile('$dir/$f');
			}
		} else {
			FileSystem.createDirectory(dir);
		}
		return dir;
	}
}

typedef Line = {
	final text:String;
	final x:Float;
	/** Its baseline, from the page's top. **/
	final y:Float;
	final end:Float;
	final size:Float;
	/** Whether only a part of the page showed when it was drawn. **/
	final clipped:Bool;
}
