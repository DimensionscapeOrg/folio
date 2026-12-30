package folio.pdf;

import folio.font.StandIn;
import folio.font.TrueType;
import folio.image.Picture;
import haxe.io.Bytes;
import haxe.io.BytesBuffer;

/**
	A PDF document written directly: pages of text, filled and outlined rectangles, lines, gradients and images.

	Coordinates are points from the top left of the page, the way a layout measures; the
	writer turns them into PDF's bottom-left space. Text is set in TrueType fonts embedded
	whole, as composite fonts addressed by glyph (Identity-H), with a ToUnicode map so the
	text can be searched and copied out of the file.
**/
class PdfDocument {
	public final pages:Array<PdfPage> = [];
	public var producer = "folio";
	public var title = "";

	final fonts:Array<EmbeddedFont> = [];
	final pictures:Array<{picture:Picture, image:PdfImage}> = [];

	public function new() {}

	@:allow(folio.pdf.PdfPage)
	function imageFor(pic:Picture):PdfImage {
		for (p in pictures) {
			if (p.picture == pic) {
				return p.image;
			}
		}
		final image = new PdfImage(pic);
		pictures.push({picture: pic, image: image});
		return image;
	}

	public function addPage(width:Float, height:Float):PdfPage {
		final p = new PdfPage(this, width, height);
		pages.push(p);
		return p;
	}

	@:allow(folio.pdf.PdfPage)
	function fontFor(wanted:TrueType):EmbeddedFont {
		final standIn = Std.downcast(wanted, StandIn);
		final other = standIn != null && standIn.knows() ? standIn : null;
		for (f in fonts) {
			// A font that stands in for two others is one file with two sets of widths.
			if (f.font == wanted.source && (other == null ? f.other == null : f.other != null && other.same(f.other))) {
				return f;
			}
		}
		final f = new EmbeddedFont(wanted.source, other, 'F${fonts.length + 1}');
		fonts.push(f);
		return f;
	}

	public function toBytes():Bytes {
		final w = new Writer();
		final catalog = w.reserve();
		final pageTree = w.reserve();
		final info = w.reserve();

		final fontRefs = new Map<String, Int>();
		for (f in fonts) {
			fontRefs.set(f.name, f.write(w));
		}
		final fontDict = [for (f in fonts) '/${f.name} ${fontRefs.get(f.name)} 0 R'].join(" ");

		final pageRefs = [];
		for (p in pages) {
			final content = w.stream("", Bytes.ofString(p.drawing()), true);
			final images = [for (i in 0...p.images.length) '/Im${i + 1} ${p.images[i].write(w)} 0 R'].join(" ");
			final shadings = [for (i in 0...p.shadings.length) '/Sh${i + 1} ${w.add(p.shadings[i])} 0 R'].join(" ");
			final page = w.add('<< /Type /Page /Parent $pageTree 0 R /MediaBox [0 0 ${num(p.width)} ${num(p.height)}]'
				+ ' /Resources << /Font << $fontDict >> /XObject << $images >> /Shading << $shadings >> >> /Contents $content 0 R >>');
			pageRefs.push(page);
		}
		w.set(pageTree, '<< /Type /Pages /Kids [${[for (r in pageRefs) '$r 0 R'].join(" ")}] /Count ${pageRefs.length} >>');
		w.set(catalog, '<< /Type /Catalog /Pages $pageTree 0 R >>');
		w.set(info, '<< /Producer ${Writer.text(producer)}${title == "" ? "" : " /Title " + Writer.text(title)} >>');
		return w.finish(catalog, info);
	}

	public static function num(v:Float):String {
		final r = Math.round(v * 1000) / 1000;
		if (r == Math.ffloor(r)) {
			return Std.string(Std.int(r));
		}
		return Std.string(r);
	}
}

/**
	A picture as the document stores it, written once however many pages draw it: a JPEG
	as its own file, other pictures as compressed samples with their transparency as a
	soft mask.
**/
class PdfImage {
	final picture:Picture;
	var ref = -1;

	@:allow(folio.pdf.PdfDocument)
	function new(picture:Picture) {
		this.picture = picture;
	}

	@:allow(folio.pdf.PdfDocument)
	function write(w:Writer):Int {
		if (ref >= 0) {
			return ref;
		}
		final p = picture;
		final space = switch p.components {
			case 1: "/DeviceGray";
			case 4: "/DeviceCMYK";
			default: "/DeviceRGB";
		}
		final head = '/Type /XObject /Subtype /Image /Width ${p.width} /Height ${p.height} /ColorSpace $space /BitsPerComponent 8';
		if (p.jpeg != null) {
			ref = w.stream('$head /Filter /DCTDecode${p.inverted ? " /Decode [1 0 1 0 1 0 1 0]" : ""}', p.jpeg, false);
		} else {
			var mask = "";
			if (p.alpha != null) {
				final m = w.stream('/Type /XObject /Subtype /Image /Width ${p.width} /Height ${p.height} /ColorSpace /DeviceGray /BitsPerComponent 8', p.alpha, true);
				mask = ' /SMask $m 0 R';
			}
			ref = w.stream(head + mask, p.samples, true);
		}
		return ref;
	}
}

/** A font as the document embeds it, with the glyphs its pages used. **/
private class EmbeddedFont {
	public final font:TrueType;

	/** The missing font whose widths it has, if it stands in for one. **/
	public final other:Null<StandIn>;
	public final name:String;
	public final used = new Map<Int, Int>();

	public function new(font:TrueType, other:Null<StandIn>, name:String) {
		this.font = font;
		this.other = other;
		this.name = name;
	}

	/** The text as glyph ids for a hex string, recording the glyphs and what they draw. **/
	public function encode(text:String):String {
		final b = new StringBuf();
		for (c in TrueType.codePoints(text)) {
			final g = font.glyph(c);
			if (!used.exists(g)) {
				used.set(g, c);
			}
			b.add(StringTools.hex(g, 4));
		}
		return b.toString();
	}

	/**
		The operators that draw a text where the text matrix is. A font that stands in for
		another draws each letter in the room the other's would take. `part` below 1 is the
		part of its width the text has, its letters closer together or each of them `narrow`.
	**/
	public function show(wanted:TrueType, text:String, size:Float, part = 1.0, narrow = false):String {
		var other = Std.downcast(wanted, StandIn);
		if (part < 1 && other != null) {
			other = other.narrowed(part);
		}
		if (other == null || other.plain()) {
			return set(text, size, part, narrow);
		}
		final b = new StringBuf();
		var stretch = 1.0;
		var pen = 0.0;
		b.add("[");
		for (g in other.placed(text, size)) {
			if (Math.abs(g.stretch - stretch) >= 0.001) {
				stretch = g.stretch;
				b.add('] TJ ${PdfDocument.num(stretch * 100)} Tz [');
			}
			// TJ takes its numbers off, in thousandths of the size.
			final back = (pen - g.x) * 1000 / stretch;
			if (Math.abs(back) >= 0.05) {
				b.add(PdfDocument.num(back));
			}
			final glyph = font.glyph(g.codePoint);
			b.add('<${encode(String.fromCharCode(g.codePoint))}>');
			pen = g.x + told(glyph) / 1000 * stretch;
		}
		b.add("] TJ");
		if (stretch != 1.0) {
			b.add(" 100 Tz");
		}
		return StringTools.replace(b.toString(), "[] TJ ", "");
	}

	/**
		A text in the font's own letters, each in the whole dots it takes on the printer, or in this `part` of
		them: closer together then, or each letter `narrow`. As List & Label writes it, a letter starts at a whole
		thousandth of an inch and what TJ takes off is cut to a whole number.
	**/
	function set(text:String, size:Float, part:Float, narrow:Bool):String {
		final em = TrueType.dots(size);
		final tall = Math.round(size / 0.072);
		final stretch = narrow ? part : 1.0;
		final b = new StringBuf();
		var run = new StringBuf();
		var dots = 0;
		var at = 0;
		var back = 0;
		var moved = false;
		for (c in TrueType.codePoints(text)) {
			if (back != 0) {
				b.add('<$run>$back');
				run = new StringBuf();
				moved = true;
			}
			run.add(encode(String.fromCharCode(c)));
			dots += font.dotsOf(c, em);
			final next = Math.round(dots * part / 0.6);
			back = Std.int(font.advance(font.glyph(c)) * 1000 / font.unitsPerEm - (next - at) * 1000 / tall / stretch);
			at = next;
		}
		b.add('<$run>');
		final shown = moved ? '[$b] TJ' : '$b Tj';
		return stretch == 1 ? shown : '${PdfDocument.num(stretch * 100)} Tz $shown 100 Tz';
	}

	/** A used glyph's advance as the document says it, in thousandths of the size. **/
	function told(glyph:Int):Int {
		return Math.round(other == null ? font.advance(glyph) * (1000 / font.unitsPerEm) : other.told(used.get(glyph)) * 1000);
	}

	public function write(w:Writer):Int {
		final scale = 1000 / font.unitsPerEm;
		final file = w.fontFile(font);
		final base = StringTools.replace(font.postScriptName == "" ? font.family : font.postScriptName, " ", "");
		final flags = 32 | (font.italic ? 64 : 0);
		final bbox = [for (v in font.bbox) Math.round(v * scale)].join(" ");
		final descriptor = w.add('<< /Type /FontDescriptor /FontName /$base /Flags $flags /FontBBox [$bbox]'
			+ ' /ItalicAngle ${PdfDocument.num(font.italicAngle)} /Ascent ${Math.round(font.ascent * scale)}'
			+ ' /Descent ${Math.round(font.descent * scale)} /CapHeight ${Math.round(font.capHeight * scale)}'
			+ ' /StemV ${font.bold ? 120 : 80} /FontFile2 $file 0 R >>');
		final glyphs = [for (g in used.keys()) g];
		glyphs.sort(Reflect.compare);
		final widths = [for (g in glyphs) '$g [${told(g)}]'].join(" ");
		final cid = w.add('<< /Type /Font /Subtype /CIDFontType2 /BaseFont /$base'
			+ ' /CIDSystemInfo << /Registry (Adobe) /Ordering (Identity) /Supplement 0 >>'
			+ ' /FontDescriptor $descriptor 0 R /W [$widths] /CIDToGIDMap /Identity >>');
		final cmap = w.stream("", Bytes.ofString(toUnicode(glyphs)), true);
		return w.add('<< /Type /Font /Subtype /Type0 /BaseFont /$base /Encoding /Identity-H'
			+ ' /DescendantFonts [$cid 0 R] /ToUnicode $cmap 0 R >>');
	}

	function toUnicode(glyphs:Array<Int>):String {
		final b = new StringBuf();
		b.add("/CIDInit /ProcSet findresource begin\n12 dict begin\nbegincmap\n");
		b.add("/CIDSystemInfo << /Registry (Adobe) /Ordering (UCS) /Supplement 0 >> def\n");
		b.add("/CMapName /Adobe-Identity-UCS def\n/CMapType 2 def\n");
		b.add("1 begincodespacerange\n<0000> <FFFF>\nendcodespacerange\n");
		var i = 0;
		while (i < glyphs.length) {
			final chunk = glyphs.slice(i, i + 100);
			b.add('${chunk.length} beginbfchar\n');
			for (g in chunk) {
				b.add('<${StringTools.hex(g, 4)}> <${utf16Hex(used.get(g))}>\n');
			}
			b.add("endbfchar\n");
			i += 100;
		}
		b.add("endcmap\nCMapName currentdict /CMap defineresource pop\nend\nend\n");
		return b.toString();
	}

	static function utf16Hex(c:Int):String {
		if (c < 0x10000) {
			return StringTools.hex(c, 4);
		}
		final v = c - 0x10000;
		return StringTools.hex(0xD800 + (v >> 10), 4) + StringTools.hex(0xDC00 + (v & 0x3FF), 4);
	}
}

/** Numbered objects written in order, with the cross-reference table at the end. **/
private class Writer {
	final out = new BytesBuffer();
	final offsets:Array<Int> = [0];
	final pending = new Map<Int, String>();
	final files:Array<{font:TrueType, id:Int}> = [];

	public function new() {
		raw("%PDF-1.7\n%âãÏÓ\n");
	}

	/** An object number to be written later, for objects that refer to each other. **/
	public function reserve():Int {
		offsets.push(-1);
		return offsets.length - 1;
	}

	public function set(id:Int, body:String) {
		offsets[id] = out.length;
		raw('$id 0 obj\n$body\nendobj\n');
	}

	public function add(body:String):Int {
		final id = reserve();
		set(id, body);
		return id;
	}

	public function stream(dict:String, data:Bytes, compress:Bool):Int {
		final id = reserve();
		offsets[id] = out.length;
		final body = compress ? haxe.zip.Compress.run(data, 6) : data;
		raw('$id 0 obj\n<< $dict /Length ${body.length}${compress ? " /Filter /FlateDecode" : ""} >>\nstream\n');
		out.add(body);
		raw("\nendstream\nendobj\n");
		return id;
	}

	/** The stream a font's file is in, written once however many fonts of the document are drawn from it. **/
	public function fontFile(font:TrueType):Int {
		for (f in files) {
			if (f.font == font) {
				return f.id;
			}
		}
		final id = stream('/Length1 ${font.bytes.length}', font.bytes, true);
		files.push({font: font, id: id});
		return id;
	}

	public function finish(root:Int, info:Int):Bytes {
		final xref = out.length;
		raw('xref\n0 ${offsets.length}\n0000000000 65535 f \n');
		for (i in 1...offsets.length) {
			raw(StringTools.lpad(Std.string(offsets[i]), "0", 10) + " 00000 n \n");
		}
		raw('trailer\n<< /Size ${offsets.length} /Root $root 0 R /Info $info 0 R >>\nstartxref\n$xref\n%%EOF\n');
		return out.getBytes();
	}

	function raw(s:String) {
		for (i in 0...s.length) {
			out.addByte(StringTools.fastCodeAt(s, i) & 0xFF);
		}
	}

	/** A PDF text string, as UTF-16 with a byte order mark so any character survives. **/
	public static function text(s:String):String {
		final b = new StringBuf();
		b.add("<FEFF");
		for (c in TrueType.codePoints(s)) {
			if (c < 0x10000) {
				b.add(StringTools.hex(c, 4));
			} else {
				final v = c - 0x10000;
				b.add(StringTools.hex(0xD800 + (v >> 10), 4) + StringTools.hex(0xDC00 + (v & 0x3FF), 4));
			}
		}
		b.add(">");
		return b.toString();
	}
}
