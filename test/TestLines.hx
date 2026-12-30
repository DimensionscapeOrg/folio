import folio.font.FontLibrary;
import folio.layout.ProjectReader;
import folio.layout.Renderer;
import folio.ll.Named;
import folio.lst.LstParser;
import folio.pdf.PdfDocument;
import folio.text.Lines;
import utest.Assert;

/**
	How a text is broken into lines and which of its blanks are printed, as List & Label did with
	the same texts and settings. Lines.lst has the text in an object two inches wide, an inch from the
	left of the page, and again in a table's cell of that place and width.
**/
class TestLines extends utest.Test {
	/** Every letter one wide. **/
	static function letters(s:String):Float {
		return s.length;
	}

	static function broken(text:String, room:Float, force = false):Array<String> {
		return Lines.broken(text, room, letters, force);
	}

	function testBlanksGoWhereTheLayoutSaysSo() {
		Assert.equals("Two blanks. And three.", Lines.tidy("  Two  blanks.  And   three. ", true));
		Assert.equals("  Two  blanks.  And   three. ", Lines.tidy("  Two  blanks.  And   three. ", false));
		// Each line by itself, and a line of nothing else stays a line.
		Assert.equals("First line\n- second one\n\nthird", Lines.tidy("First line  \n     - second  one \n  \n third\n", true));
		// One new line at the end begins no line, more of them do, and so do those before the text.
		Assert.equals("\n\nthird\n", Lines.tidy("\n\nthird\n\n", true));
		Assert.equals("one\ntwo", Lines.tidy("one¶two¶", true));
		Assert.equals("tab x y", Lines.tidy("tab\tx\t\ty", true));
		Assert.equals("tab x  y", Lines.tidy("tab\tx\t\ty", false));
	}

	function testALineIsBrokenAtBlanks() {
		Assert.same(["the words", "of one", "line"], broken("the words of one line", 9));
		Assert.same(["ab cd", "", "ef"], broken("ab cd\n\nef", 9));
		// Not at a hyphen or a stroke.
		Assert.same(["a-b-c-d-e-f", "g/h/i/j/k/l"], broken("a-b-c-d-e-f g/h/i/j/k/l", 9));
	}

	function testBlanksAtABreakAreNotPrintedAndThoseALineBeginsWithAre() {
		Assert.same(["   the  w", "of  it"], broken("   the  w   of  it", 9));
		Assert.same(["the words", "more"], broken("the words   more  ", 9));
	}

	function testATextOfNothingTakesNoLine() {
		Assert.isTrue(Lines.nothing("", false) && Lines.nothing("", true) && Lines.nothing("  ", true));
		Assert.isFalse(Lines.nothing("  ", false) || Lines.nothing("\n", true) || Lines.nothing("\n", false));
	}

	function testALineIsToldWhetherItsTextRunsOn() {
		final runs = [];
		Lines.broken("the words of one line\nand a\nthird one here", 9, letters, false, runs);
		// the words | of one | line, and a, third one | here
		Assert.same([true, true, false, false, true, false], runs);
	}

	function testAWordTooLongIsBrokenOnlyWhereForced() {
		Assert.same(["to", "Wolfeschlegel", "Jr."], broken("to Wolfeschlegel Jr.", 9));
		// It begins a line of its own, and what follows goes on in its last.
		Assert.same(["to", "Wolfeschl", "egel Jr."], broken("to Wolfeschlegel Jr.", 9, true));
		Assert.same(["abc", "def", "g h"], broken("abcdefg h", 3, true));
		// Not even one letter fits: one a line, and an end.
		Assert.same(["a", "b", "c"], broken("abc", 0.5, true));
	}

	function testLettersStandCloserDownToAPoint() {
		Assert.equals(1.0, Lines.closeness(9, 9));
		Assert.equals(0.95, Lines.closeness(100, 95));
		Assert.equals(Lines.CLOSEST, Lines.closeness(100, 50));
	}

	// AS A REPORT PRINTS IT ---------------------------------------------------------

	static inline final LEFT = 72.0;
	static inline final ROOM = 144.0;

	/** Lines.lst's lines as a reader of the document finds them: of the object, then of the cell. **/
	function drawn(words:String, wrap = 1, force = false, space = true, align = 0, passed = true, standIn = false):{text:Array<Fixtures.Line>, cell:Array<Fixtures.Line>, pages:Int} {
		final library = Fixtures.library();
		final font = library.find("x", false, false).source;
		var layout = StringTools.replace(Fixtures.text("Lines.lst"), "\r", "");
		for (k => v in [
			'"FAMILY"' => standIn ? '"Trebuchet MS"' : '"${font.family}"', "ALIGN" => '$align', "WRAP" => '$wrap',
			"FORCE" => force ? "True" : "False", "SPACE" => space ? "True" : "False"
		]) {
			Assert.isTrue(layout.indexOf('=$k\n') > 0, k);
			layout = StringTools.replace(layout, '=$k\n', '=$v\n');
		}
		final doc = new PdfDocument();
		final variables = new Named();
		variables.set("Words", words);
		variables.set("Passed", passed ? "true" : "false");
		final row = new Named();
		row.set("Words", words);
		new Renderer(library).render(doc, ProjectReader.read(LstParser.parse(layout), "test/fixtures"), {
			variables: variables,
			tables: [{id: "First", rows: [row]}, {id: "Second", rows: [row]}]
		});
		final all = Fixtures.lines(doc.pages[0], standIn ? library.find("Trebuchet MS", false, false) : font);
		final text = all.filter(l -> l.y < 432);
		final cell = all.filter(l -> l.y >= 432);
		return {text: text, cell: cell, pages: doc.pages.length};
	}

	static function texts(lines:Array<Fixtures.Line>):Array<String> {
		return [for (l in lines) l.text];
	}

	static final NAME = "Bartholomew Montgomery-Wolfeschlegelsteinhausen-Bergerdorff Jr.";

	function testALongNameIsBrokenAtTheEdgeWhereForced() {
		final d = drawn(NAME, 1, true);
		Assert.equals("Bartholomew", d.text[0].text);
		Assert.equals(NAME, texts(d.text)[0] + " " + texts(d.text).slice(1).join(""));
		Assert.same(texts(d.text).concat(["second"]), texts(d.cell));
		for (l in d.text) {
			Assert.isTrue(l.end <= LEFT + ROOM + 0.01, '${l.text} ends at ${l.end}');
		}
	}

	function testALongWordStandsCloserAndACellCutsIt() {
		final d = drawn(NAME);
		Assert.same(["Bartholomew", "Montgomery-Wolfeschlegelsteinhausen-Bergerdorff", "Jr."], texts(d.text));
		final font = Fixtures.library().find("x", false, false).source;
		// In an object it runs over, its letters closer; in a cell it ends at the cell's edge.
		Assert.floatEquals(font.width(d.text[1].text, 10) * Lines.CLOSEST, d.text[1].end - LEFT, 1);
		Assert.isFalse(d.text[1].clipped);
		final cut = d.cell[1];
		Assert.isTrue(cut.clipped);
		Assert.isTrue(StringTools.startsWith(d.text[1].text, cut.text) && cut.text.length < d.text[1].text.length, cut.text);
		Assert.isTrue(cut.end >= LEFT + ROOM && cut.end < LEFT + ROOM + 10, "ends at " + cut.end);
		Assert.same([false, true, false, false], [for (l in d.cell) l.clipped]);
	}

	function testALittleTooLongFitsWithItsLettersCloser() {
		final font = Fixtures.library().find("x", false, false).source;
		var word = "w";
		while (font.width(word + "-w", 10) * 0.93 < ROOM) {
			word += "-w";
		}
		Assert.isTrue(font.width(word, 10) > ROOM);
		for (align in [0, 2]) {
			final d = drawn(word, 1, false, true, align);
			for (l in [d.text[0], d.cell[0]]) {
				Assert.equals(word, l.text);
				Assert.floatEquals(LEFT, l.x, 0.01);
				Assert.floatEquals(LEFT + ROOM, l.end, 0.6);
				Assert.isFalse(l.clipped);
			}
		}
	}

	function testANumberTooLongForItsCellIsCutAtItsEnd() {
		final number = "1234567890123456789012345678901234567890";
		final d = drawn(number, 1, false, true, 2);
		Assert.floatEquals(LEFT, d.cell[0].x, 0.01);
		Assert.isTrue(StringTools.startsWith(number, d.cell[0].text));
		// An object keeps its right edge instead.
		Assert.floatEquals(LEFT + ROOM, d.text[0].end, 1);
		Assert.isTrue(d.text[0].x < LEFT);
	}

	function testTheOtherWaysToFit() {
		final words = "The words of this line are too many for one line of two inches";
		final cut = drawn(words, 0).text;
		Assert.equals(1, cut.length);
		Assert.isTrue(StringTools.startsWith(words, cut[0].text) && cut[0].text.length < words.length);
		Assert.isTrue(cut[0].end >= LEFT + ROOM - 0.6 && cut[0].end < LEFT + ROOM + 10, "ends at " + cut[0].end);
		final narrow = drawn(words, 3).text;
		Assert.same([words], texts(narrow));
		Assert.floatEquals(LEFT + ROOM, narrow[0].end, 0.1);
		Assert.equals(10.008, narrow[0].size);
		final small = drawn(NAME, 4).text;
		Assert.same(["Bartholomew", "Montgomery-Wolfeschlegelsteinhausen-Bergerdorff", "Jr."], texts(small));
		// The largest half point it fits at.
		final half = small[0].size * 2;
		Assert.floatEquals(Math.round(half), half, 0.08);
		Assert.isTrue(small[0].size < 10 && small[1].end <= LEFT + ROOM + 0.1);
		Assert.isTrue(LEFT + (small[1].end - LEFT) * (small[0].size + 0.5) / small[0].size > LEFT + ROOM);
		Assert.equals(10.008, drawn("Short", 4).text[0].size);
	}

	function testBlanksOfAReport() {
		final words = "  One.  Two\n     - three";
		Assert.same(["One. Two", "- three"], texts(drawn(words).text));
		Assert.same(["One. Two", "- three", "second"], texts(drawn(words).cell));
		Assert.same(["  One.  Two", "     - three"], texts(drawn(words, 1, false, false).text));
	}

	function testAStandInIsSetCloserToo() {
		final d = drawn(NAME, 1, false, true, 0, true, true);
		final wide = Fixtures.library().find("Trebuchet MS", false, false).width(d.text[1].text, 10) * Lines.CLOSEST;
		Assert.floatEquals(LEFT + wide, d.text[1].end, 1);
	}

	/** A certificate may have such a formula: its second table begins a page only where something failed. **/
	function testATableBeginsAPageWhenItsFormulaSaysSo() {
		Assert.equals(1, drawn("words").pages);
		Assert.equals(2, drawn("words", 1, false, true, 0, false).pages);
	}
}
