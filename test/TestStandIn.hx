import folio.font.FontLibrary;
import folio.font.StandIn;
import folio.layout.ProjectReader;
import folio.layout.Renderer;
import folio.ll.Named;
import folio.ll.PdfOutput;
import folio.ll.Trace;
import folio.lst.LstParser;
import folio.pdf.PdfDocument;
import utest.Assert;

/**
	A font in the place of one that is not installed. The computer of these tests has one
	font and no other: whichever of Liberation Sans, DejaVu Sans and Arial the tests'
	own computer has, under the name Liberation Sans, so that the family asked for is
	missing on every computer.
**/
class TestStandIn extends utest.Test {
	var library = new FontLibrary([]);
	var one = "";

	function setup() {
		final dir = Fixtures.scratch();
		var found:Null<String> = null;
		function look(at:String, deep:Int) {
			if (found != null || deep > 4 || !sys.FileSystem.exists(at)) {
				return;
			}
			for (n in sys.FileSystem.readDirectory(at)) {
				final p = '$at/$n';
				if (["liberationsans-regular.ttf", "dejavusans.ttf", "arial.ttf"].indexOf(n.toLowerCase()) >= 0) {
					found = p;
				} else if (sys.FileSystem.isDirectory(p)) {
					look(p, deep + 1);
				}
			}
		}
		for (at in FontLibrary.systemDirs()) {
			look(at, 0);
		}
		if (found == null) {
			throw "no font to test with";
		}
		one = '$dir/one.ttf';
		sys.io.File.copy(found, one);
		library = new FontLibrary([dir]);
	}

	/** Trebuchet MS's own numbers, by hand from its table: T 1189, r 796, e 1117, b 1141, space 617, of 2048. **/
	function testATextIsAsWideAsInTheMissingFont() {
		final font = library.find("Trebuchet MS", false, false);
		Assert.isOfType(font, StandIn);
		Assert.floatEquals((1189 + 796 + 1117 + 1141 + 617) / 2048 * 10, font.width("Treb ", 10));
		Assert.same(["Trebuchet MS"], library.missing);
		// A style is a table of its own.
		Assert.notEquals(font.width("Treb", 10), library.find("Trebuchet MS", true, false).width("Treb", 10));
		// Lines sit where they sat: the heights are the missing font's too.
		Assert.floatEquals(1923 / 2048, font.ascent / font.unitsPerEm, 0.001);
	}

	function testEveryLetterStaysInItsRoom() {
		final font = cast(library.find("Trebuchet MS", false, false), StandIn);
		final text = "The quick brown fox, 0123456789 & (JUMPS) over: 100% \"lazy\" dogs.";
		final placed = font.placed(text);
		final real = font.source;
		var x = 0.0;
		for (i in 0...text.length) {
			final g = real.glyph(StringTools.fastCodeAt(text, i));
			final b = real.bounds(g);
			final end = x + font.width(text.charAt(i), 1);
			if (b != null) {
				// No further to the left than it leans out of its own room, as DejaVu Sans's J does.
				final lean = Math.min(0, b.left / real.unitsPerEm);
				Assert.isTrue(placed[i].x + b.left / real.unitsPerEm * placed[i].stretch > x + lean - 0.03, text.charAt(i) + " starts in its room");
				Assert.isTrue(placed[i].x + b.right / real.unitsPerEm * placed[i].stretch < end + 0.03, text.charAt(i) + " ends in it");
			}
			x = end;
		}
	}

	/** A reader of the PDF takes a gap between two letters for a space, and a search then misses the word. **/
	function testNoGapInAWordReadsAsASpace() {
		for (style in [false, true]) {
			final font = cast(library.find("Trebuchet MS", style, false), StandIn);
			// Every letter behind every other: the gap is what the document's width leaves of the first one's room.
			final starts = [for (c in 33...127) {c: String.fromCharCode(c), x: font.placed(String.fromCharCode(c))[0]}];
			for (one in starts) {
				final end = one.x.x + font.told(one.x.codePoint) * one.x.stretch - font.width(one.c, 1);
				final far = [for (next in starts) if (next.x.x - end > 0.0501) next.c].join("");
				Assert.equals("", far, 'behind ${one.c}');
			}
		}
	}

	function testAFamilyNobodyKnowsKeepsTheFontsOwnWidths() {
		final font = library.find("No Such Family", false, false);
		Assert.isOfType(font, StandIn);
		Assert.floatEquals(font.source.width("Words", 10), font.width("Words", 10));
		// And is drawn as that font is, from the same font of the document.
		final doc = new PdfDocument();
		final page = doc.addPage(100, 100);
		page.text(font.source, 10, 0, 5, 20, "ab");
		page.text(font, 10, 0, 5, 20, "ab");
		final lines = page.operators().split("\n").filter(l -> l != "");
		Assert.equals(2, lines.length);
		Assert.equals(lines[0], lines[1]);
		Assert.equals(2, doc.toBytes().toHex().split(haxe.io.Bytes.ofString("/CIDFontType2").toHex()).length);
		// Narrowed, its letters are narrower and the document's font the same one.
		page.text(cast(font, StandIn).narrowed(0.9), 10, 0, 5, 20, "ab");
		Assert.isTrue(page.operators().indexOf(" Tz") > 0);
		Assert.equals(2, doc.toBytes().toHex().split(haxe.io.Bytes.ofString("/CIDFontType2").toHex()).length);
	}

	function testAnInstalledFontIsItself() {
		final doc = new PdfDocument();
		final page = doc.addPage(100, 100);
		final font = library.find("Trebuchet MS", false, false).source;
		page.text(font, 10, 0, 5, 20, "ab");
		Assert.isTrue(~/BT 0 0 0 rg \/F1 10 Tf 5 80 Td <[0-9A-F]{8}> Tj ET\n$/.match(page.operators()), page.operators());
	}

	function testOneFileInTheDocumentHoweverManyItStandsInFor() {
		final doc = new PdfDocument();
		final page = doc.addPage(100, 100);
		for (family in ["Trebuchet MS", "Arial", "Gill Sans MT"]) {
			page.text(library.find(family, false, false), 10, 0, 5, 20, "ab");
		}
		final written = doc.toBytes().toHex();
		Assert.equals(2, written.split(haxe.io.Bytes.ofString("/Length1").toHex()).length);
		// Three sets of widths, and a narrower text has no fourth.
		page.text(cast(library.find("Arial", false, false), StandIn).narrowed(0.9), 10, 0, 5, 20, "ab");
		final again = doc.toBytes().toHex();
		Assert.equals(4, again.split(haxe.io.Bytes.ofString("/CIDFontType2").toHex()).length);
		// Whatever is widened or narrowed is ended with its text.
		for (line in page.operators().split("\n")) {
			Assert.equals(line.indexOf(" Tz") >= 0, StringTools.endsWith(line, " 100 Tz ET"), line);
		}
	}

	/** The text object of `layout` in `family`, drawn: the pages' operators, and what was said to be squeezed. **/
	function drawn(family:String, words:String, height:Float):{said:Array<String>, lines:Array<{size:Float, y:Float}>} {
		final layout = StringTools.replace(StringTools.replace(Fixtures.text("StandIn.lst"), "FAMILY", family), "HEIGHT", Std.string(Std.int(height * 25400)));
		final doc = new PdfDocument();
		final variables = new Named();
		variables.set("Words", words);
		final renderer = new Renderer(library);
		renderer.render(doc, ProjectReader.read(LstParser.parse(layout), "test/fixtures"), {variables: variables, tables: []});
		final at = ~/BT .*? \/F1 ([0-9.]+) Tf [0-9.]+ ([0-9.]+) Td/;
		return {
			said: renderer.squeezed,
			lines: [for (l in doc.pages[0].operators().split("\n")) if (at.match(l)) {size: Std.parseFloat(at.matched(1)), y: Std.parseFloat(at.matched(2))}]
		};
	}

	/** The widths a reader of the document finds, which are not the font file's. **/
	function testTheDocumentSaysTheRoomOfEachLetter() {
		final doc = new PdfDocument();
		final font = cast(library.find("Trebuchet MS", false, false), StandIn);
		doc.addPage(100, 100).text(font, 10, 0, 5, 20, "/");
		final glyph = font.source.glyph("/".code);
		final told = Math.round(font.told("/".code) * 1000);
		Assert.floatEquals(font.width("/", 1), told / 1000 * font.placed("/")[0].stretch, 0.001);
		Assert.notEquals(Math.round(font.source.width("/", 1000)), told);
		Assert.isTrue(doc.toBytes().toHex().indexOf(haxe.io.Bytes.ofString('/W [$glyph [$told]]').toHex()) > 0, '$glyph [$told]');
	}

	/** The one font with other names of the same length, or with its outlines out of reach. **/
	function changed(from:String, to:String, wide:Bool):haxe.io.Bytes {
		final hex = sys.io.File.getBytes(one).toHex();
		final code = function(s:String):String return [for (i in 0...s.length) (wide ? "00" : "") + StringTools.hex(s.charCodeAt(i), 2)].join("").toLowerCase();
		final made = StringTools.replace(hex, code(from), code(to));
		Assert.notEquals(hex, made);
		return haxe.io.Bytes.ofHex(made);
	}

	function testAFontWithoutLettersIsNoStandIn() {
		final dir = Fixtures.scratch();
		sys.io.File.saveBytes('$dir/hollow.ttf', changed("glyf", "glyx", false));
		Assert.raises(function() new FontLibrary([dir]).find("Trebuchet MS", false, false), haxe.Exception);
		// Beside one that has them it is passed over, though its family is asked for first.
		final other = [for (_ in 0...library.find("x", false, false).source.family.length) "q"].join("");
		sys.io.File.saveBytes('$dir/real.ttf', changed(library.find("x", false, false).source.family, other, true));
		Assert.equals(other, new FontLibrary([dir]).find("Trebuchet MS", false, false).source.family);
	}

	function testAFontInstalledMeanwhileIsInTheNextReportAndSqueezingIsTold() {
		final family = library.find("x", false, false).source.family;
		final made = [for (i in 0...family.length) String.fromCharCode("k".code + i % 9)].join("");
		final dir = Fixtures.scratch();
		sys.io.File.saveContent('$dir/Late.lst', StringTools.replace(StringTools.replace(Fixtures.text("StandIn.lst"), "FAMILY", made), "HEIGHT", "25400"));
		final long = [for (i in 0...9) "line " + i].join("\n");
		final storage = haxe.Json.stringify({reports: [{path: '$dir/Late.lst', layout: "Late.lst", variables: {Words: long}, tables: []}]});
		final tell = Trace.tell;
		final said:Array<String> = [];
		Trace.tell = function(what:String) said.push(what);
		final was = Sys.getEnv("FOLIO_FONTS");
		Sys.putEnv("FOLIO_FONTS", dir);
		PdfOutput.convert(storage);
		Assert.equals(1, said.length);
		Assert.isTrue(said[0].indexOf("Late.lst") >= 0 && said[0].indexOf(made) > 0, said[0]);
		sys.io.File.saveBytes('$dir/late.ttf', changed(family, made, true));
		// Set in the font itself now, so nothing is squeezed and nothing said.
		PdfOutput.convert(storage);
		Assert.equals(1, said.length);
		Sys.putEnv("FOLIO_FONTS", was == null ? "" : was);
		Trace.tell = tell;
	}

	function testATextThatFitsIsLeftAlone() {
		final r = drawn("Trebuchet MS", "Short", 0.5);
		Assert.same([], r.said);
		Assert.same([10.0], [for (l in r.lines) l.size]);
	}

	function testLinesOfBlanksAreNotToldOf() {
		final blanks = [for (i in 0...9) " "].join("\n");
		Assert.same([], drawn("Trebuchet MS", blanks, 1.0).said);
		final said = drawn("Trebuchet MS", blanks + "\nThe words", 1.0).said;
		Assert.equals(1, said.length);
		Assert.isTrue(said[0].indexOf("The words") > 0, said[0]);
	}

	function testNoLineIsDroppedInAStandIn() {
		final long = [for (i in 0...9) "a line of words number " + i].join("\n");
		final r = drawn("Trebuchet MS", long, 1.0);
		Assert.equals(9, r.lines.length);
		Assert.equals(1, r.said.length);
		Assert.isTrue(r.said[0].indexOf("Trebuchet MS") > 0, r.said[0]);
		Assert.isTrue(r.lines[0].size < 10);
		// All of it inside the object, whose foot is 2 inches from the top of an 11 inch page.
		for (l in r.lines) {
			Assert.isTrue(l.y >= 792 - 144 - 0.01, "at " + l.y);
		}
		// More than any size makes room for: still all of it.
		final longer = [for (i in 0...80) "line " + i].join("\n");
		Assert.equals(80, drawn("Trebuchet MS", longer, 1.0).lines.length);
	}

	function testAnInstalledFontDropsWhatListAndLabelDrops() {
		final long = [for (i in 0...9) "a line of words number " + i].join("\n");
		final r = drawn(library.find("Trebuchet MS", false, false).source.family, long, 1.0);
		Assert.same([], r.said);
		Assert.equals(5, r.lines.length);
	}
}
