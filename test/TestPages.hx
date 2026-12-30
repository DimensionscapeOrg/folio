import folio.layout.ProjectReader;
import folio.layout.Renderer;
import folio.ll.Named;
import folio.lst.LstParser;
import folio.pdf.PdfDocument;
import utest.Assert;

/**
	What goes on which page and where on it, as List & Label did with the same layouts. The layouts are
	written here: a letter page with one object from an inch down and an inch in, all in the tests' one font.
**/
class TestPages extends utest.Test {
	static inline final TOP = 72.0;
	static inline final LEFT = 72.0;
	static inline final INCH = 25400;

	/** From one line's baseline to the next, and from a line's top to its baseline. **/
	var pitch:Float;
	var ascent:Float;

	function setupClass() {
		final reach = Fixtures.library().find("x", false, false).source.reach(83);
		pitch = Math.round((reach.above + reach.below) / 0.6) * 0.072;
		ascent = Math.round(reach.above / 0.6) * 0.072;
	}

	// LAYOUTS -----------------------------------------------------------------------

	/** `rows` is how many rows the first table has, each with its number as `N`; every other has one. **/
	function report(object:String, tables:Array<String>, ?fields:Map<String, String>, wide = false, rows = 1):Array<Array<Fixtures.Line>> {
		final variables = new Named();
		for (k => v in (fields ?? [])) {
			variables.set(k, v);
		}
		final library = Fixtures.library();
		final doc = new PdfDocument();
		new Renderer(library).render(doc, ProjectReader.read(LstParser.parse('[Description]
 Units=SCM-Units
 Metric=2
[PageLayouts]
 [@PageLayouts]
  {
  [PageLayouts]
   {
   [PageLayout]
	{
	PaperFormat.cx=${wide ? 279400 : 215900}
	PaperFormat.cy=${wide ? 215900 : 279400}
	PaperFormat.Orientation=${wide ? 2 : 1}
	}
   }
  }
$object'), "test/fixtures"), {variables: variables, tables: [
			for (i => t in tables)
				{
					id: t,
					rows: [
						for (n in 0...(i == 0 ? rows : 1)) {
							final row = new Named();
							for (k => v in (fields ?? [])) {
								row.set(k, v);
							}
							row.set("N", '${n + 1}');
							row;
						}
					]
				}
		]});
		pages = doc.pages;
		return [for (p in doc.pages) Fixtures.lines(p, library.find("x", false, false).source)];
	}

	var pages:Array<folio.pdf.PdfPage>;

	static function place(id:Int, kind:String, height:Float):String {
		return '[Object]
 ObjectID=$id
 ObjectName=$kind
 Identifier=$kind$id
 Condition=True
 Position/Left=$INCH
 Position/Top=$INCH
 Position/Width=${2 * INCH}
 Position/Height=${Math.round(height / 72 * INCH)}
';
	}

	static function face():String {
		return '"${Fixtures.library().find("x", false, false).source.family}"';
	}

	/** Paragraphs, each its text and its other settings. **/
	static function text(height:Float, paragraphs:Array<{text:String, ?with:Array<String>}>):String {
		return place(1, "Text", height) + " [@Lines]\n  {\n  [Lines]\n   {\n" + [
			for (p in paragraphs)
				'   [Line]\n\t{\n\t[Font]\n\t {\n\t Default=False\n\t FaceName=${face()}\n\t Size=10\n\t }\n\tCondition=True\n\tText=${p.text}\n${[for (w in p.with ?? []) '\t$w\n'].join("")}\t}\n'
		].join("") + "   }\n  }";
	}

	static function container(height:Float, tables:Array<String>):String {
		return place(2, "Report Container", height) + ' DefaultFont/Default=False\n DefaultFont/FaceName=${face()}\n DefaultFont/Size=10\n [@Tables]\n  {\n  [Tables]\n   {\n${tables.join("")}   }\n  }';
	}

	/** A table with a line in its header for each of these, and one in its body for each row given. **/
	static function table(id:String, header:Array<String>, body:Array<String>, condition = "True"):String {
		function lines(name:String, of:Array<String>):String {
			return of.length == 0 ? "" : '\t[$name]\n\t {\n\t [Lines]\n\t  {\n${of.join("")}\t  }\n\t }\n';
		}
		return '   [Table]\n\t{\n\tTableType=List\n\tTableID=$id\n\tCondition=$condition\n\tColumnCount=0\n\tWrapBefore=False\n\tDistanceTop=0\n${lines("Header", header)}${lines("Body", body)}\t}\n';
	}

	/** A line of cells an inch wide each. **/
	static function line(cells:Array<String>, ?options:Array<String>, ?settings:Array<String>):String {
		return '\t  [Line]\n\t   {\n${[for (o in options ?? []) '\t   $o\n'].join("")}\t   [Columns]\n\t\t{\n' + [
			for (c in cells)
				'\t\t[Column]\n\t\t {\n\t\t Text=$c\n\t\t Width=$INCH\n${[for (s in settings ?? []) '\t\t $s\n'].join("")}\t\t }\n'
		].join("") + "\t\t}\n\t   }\n";
	}

	/** So many lines of text as one formula, each a letter and its number. **/
	static function many(letter:String, n:Int):String {
		return [for (i in 0...n) '"$letter${i + 1}"'].join("+chr$(10)+");
	}

	static function named(letter:String, from:Int, to:Int):Array<String> {
		return [for (i in from...to + 1) '$letter$i'];
	}

	static function quoted(names:Array<String>):Array<String> {
		return [for (n in names) line(['"$n"'])];
	}

	static function texts(pages:Array<Array<Fixtures.Line>>):Array<Array<String>> {
		return [for (p in pages) [for (l in p) l.text]];
	}

	/** Every page's lines stand one below the other from the container's top, and none below its foot. **/
	function standFromTheTop(pages:Array<Array<Fixtures.Line>>, room:Float) {
		for (p in pages) {
			for (i => l in p) {
				Assert.floatEquals(TOP + ascent + i * pitch, l.y, 0.02, '${l.text} at ${l.y}');
				Assert.isTrue(l.y - ascent + pitch <= TOP + room + 0.02, '${l.text} is below the foot');
			}
		}
	}

	// ROWS AND HEADERS --------------------------------------------------------------

	/** A container with room for ten lines and a little. **/
	var ten(get, never):Float;

	function get_ten():Float {
		return pitch * 10.3;
	}

	function testRowsThatDoNotFitGoOnBelowTheHeaderAgain() {
		final d = report(container(ten, [table("A", quoted(["head"]), [line(['"r" + N'])])]), ["A"], null, false, 12);
		Assert.same([["head"].concat(named("r", 1, 9)), ["head"].concat(named("r", 10, 12))], texts(d));
		standFromTheTop(d, ten);
	}

	function testALongHeaderRunsOnToTheNextPageAndIsNotBegunAgain() {
		final d = report(container(ten, [table("A", [], quoted(named("a", 1, 6))), table("B", quoted(named("h", 1, 6)), quoted(["row"]))]), ["A", "B"]);
		Assert.same([named("a", 1, 6).concat(named("h", 1, 4)), ["h5", "h6", "row"]], texts(d));
		standFromTheTop(d, ten);
	}

	function testAHeaderTallerThanAPageIsPrintedOnce() {
		final d = report(container(ten, [table("A", quoted(named("h", 1, 14)), quoted(["row"]))]), ["A"]);
		Assert.same([named("h", 1, 10), named("h", 11, 14).concat(["row"])], texts(d));
		standFromTheTop(d, ten);
	}

	function testATableBeginsWhereItsHeadersFirstLineAndItsFirstRowHaveRoom() {
		final after = (n:Int) -> texts(report(container(ten, [table("A", [], quoted(named("a", 1, n))), table("B", quoted(["h1", "h2"]), quoted(["row"]))]), ["A", "B"]));
		Assert.same([named("a", 1, 7).concat(["h1", "h2", "row"])], after(7));
		// Room for one line of the header and the row, not for both of the header's.
		Assert.same([named("a", 1, 8).concat(["h1", "h2"]), ["h1", "h2", "row"]], after(8));
		Assert.same([named("a", 1, 9), ["h1", "h2", "row"]], after(9));
	}

	/** A row of two lines stays together, and one that is not at a page's top goes to the next. **/
	function testARowsLinesGoToTheNextPageTogether() {
		final d = report(container(ten, [table("A", [], [line(['"p" + N']), line(['"q" + N']), line(['"r" + N'])])]), ["A"], null, false, 4);
		Assert.same([[for (n in 1...4) for (l in ["p", "q", "r"]) l + n], ["p4", "q4", "r4"]], texts(d));
	}

	function testARowTallerThanAPageIsBrokenBetweenItsLines() {
		final d = report(container(ten, [table("A", quoted(["head"]), [line([many("x", 25)])])]), ["A"]);
		Assert.same([["head"].concat(named("x", 1, 9)), ["head"].concat(named("x", 10, 18)), ["head"].concat(named("x", 19, 25))], texts(d));
		standFromTheTop(d, ten);
	}

	function testTheShorterCellsOfABrokenRowAreNotPrintedTwice() {
		final d = report(container(ten, [table("A", [], [line([many("x", 12), many("y", 3)])])]), ["A"]);
		Assert.same([named("x", 1, 10).concat(named("y", 1, 3)), named("x", 11, 12)], texts(d));
	}

	function testARowThatFitsAPageIsNotBroken() {
		final d = report(container(ten, [table("A", [], quoted(named("a", 1, 5))), table("B", [], [line([many("x", 6)])])]), ["A", "B"]);
		Assert.same([named("a", 1, 5), named("x", 1, 6)], texts(d));
	}

	// TWO TABLES OF ONE NAME ----------------------------------------------------------

	/** A checklist may have two of one name, each for its own kind of list. **/
	function testOfTwoTablesAlikeTheOneWhoseConditionHoldsIsDrawn() {
		final pair = container(ten, [
			table("A", [], quoted(["as built"]), "Built"),
			table("A", [], quoted(["as designed"]), "not Built"),
			table("B", [], quoted(["after"]))
		]);
		Assert.same([["as built", "after"]], texts(report(pair, ["A", "B"], ["Built" => "true"])));
		Assert.same([["as designed", "after"]], texts(report(pair, ["A", "B"], ["Built" => "false"])));
	}

	function testTwoTablesAlikeThatBothHoldAreDrawnInTheirOrder() {
		final pair = container(ten, [table("A", [], quoted(["one"])), table("A", [], quoted(["two"]))]);
		Assert.same([["one", "two"]], texts(report(pair, ["A", "A"])));
	}

	// INSIDE A LINE -------------------------------------------------------------------

	function testJustifiedLinesFillTheRoomWhereTheirTextRunsOn() {
		final words = '"The words of this text are too many for one line of two inches and take three or more."+chr$(10)+"And so on."';
		for (justified in [true, false]) {
			final d = report(text(144, [{text: words, with: ['Adjusted=${justified ? "True" : "False"}']}]), [])[0];
			final ends:Map<Int, {from:Float, to:Float}> = [];
			final rows = [];
			for (w in d) {
				final row = Math.round((w.y - TOP - ascent) / pitch);
				if (rows.indexOf(row) < 0) {
					rows.push(row);
				}
				final e = ends.get(row);
				ends.set(row, {from: e == null ? w.x : Math.min(e.from, w.x), to: e == null ? w.end : Math.max(e.to, w.end)});
			}
			Assert.isTrue(rows.length > 3);
			for (row in rows) {
				Assert.floatEquals(LEFT, ends.get(row).from, 0.01);
				final full = Math.abs(ends.get(row).to - LEFT - 144) < 0.15;
				// Two of them end where the text says so.
				Assert.equals(justified && row < rows.length - 2, full, 'line $row ends at ${ends.get(row).to}');
			}
		}
	}

	function testATablesIndentAndACellsAlignmentMayBeFormulas() {
		final body = [
			line(['"x"'], ["[Options]", " {", " [ReservedSpace]", "  {", "  Left=#Cond(Deep, 0.5, 0.25)", "  }", " }"]),
			line(['"y"'], [], ["Align=Cond(Deep, 2, 0)"])
		];
		final at = (deep:String) -> report(container(ten, [table("A", [], body)]), ["A"], ["Deep" => deep])[0];
		Assert.floatEquals(LEFT + 36, at("true")[0].x, 0.02);
		Assert.floatEquals(LEFT + 18, at("false")[0].x, 0.02);
		Assert.floatEquals(LEFT + 72, at("true")[1].end, 0.15);
		Assert.floatEquals(LEFT, at("false")[1].x, 0.02);
	}

	// A TEXT OBJECT'S FOOT --------------------------------------------------------------

	function testALineIsCutOffAtItsObjectsFoot() {
		final d = report(text(pitch * 2.5, [{text: many("x", 5)}]), [])[0];
		Assert.same(["x1", "x2", "x3"], [for (l in d) l.text]);
		Assert.same([false, false, true], [for (l in d) l.clipped]);
	}

	function testSpaceBetweenLinesAndBetweenParagraphs() {
		final d = report(text(144, [{text: many("x", 2), with: ["Spacing.Line=3", "Spacing.Paragraph=5"]}, {text: '"y1"'}]), [])[0];
		Assert.same(["x1", "x2", "y1"], [for (l in d) l.text]);
		Assert.floatEquals(pitch + 3, d[1].y - d[0].y, 0.01);
		Assert.floatEquals(pitch + 5, d[2].y - d[1].y, 0.01);
	}

	// THE PAGE --------------------------------------------------------------------------

	function testAPageIsDrawnAtListLabelsScaleWhicheverWayItLies() {
		for (wide in [false, true]) {
			report(text(144, [{text: '"x"'}]), [], wide);
			Assert.floatEquals(wide ? 0.998639 : 1.000392, pages[0].across, 1e-6);
			Assert.floatEquals(wide ? 1.000392 : 0.998639, pages[0].down, 1e-6);
		}
	}
}
