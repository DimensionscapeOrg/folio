package folio.font;

import sys.FileSystem;

/**
	The fonts installed where folio runs, found by family name and style.

	A layout names a font the way a font picker does ("Trebuchet MS", bold). Each font
	file says which family and style it is, so the library reads every file's names once
	and answers from that. A family that is not installed falls back to one that is, as a
	`StandIn` that takes the room the missing one would, so a report always prints; `missing`
	lists the families that fell back.
**/
class FontLibrary {
	public final missing:Array<String> = [];

	final faces:Array<Face> = [];
	final loaded = new Map<String, TrueType>();
	final standIns = new Map<String, StandIn>();

	/** What stands in for a family that is not installed, the first of these that is. **/
	static final FALLBACKS = [
		"arial", "liberation sans", "arimo", "dejavu sans", "helvetica", "freesans", "noto sans", "open sans", "ubuntu", "cantarell", "roboto"
	];

	public function new(?dirs:Array<String>) {
		for (dir in (dirs == null ? systemDirs() : dirs)) {
			scan(dir, 0);
		}
	}

	/**
		The folders searched for fonts: those `FOLIO_FONTS` lists first, separated as the
		system separates a path list (";" on Windows, ":" elsewhere), so a server can carry
		the fonts its layouts name; then the system's own.
	**/
	public static function systemDirs():Array<String> {
		final own = Sys.getEnv("FOLIO_FONTS");
		final first = own == null || own == "" ? [] : own.split(Sys.systemName() == "Windows" ? ";" : ":");
		return first.concat(installedDirs());
	}

	static function installedDirs():Array<String> {
		return switch Sys.systemName() {
			case "Windows":
				final root = Sys.getEnv("WINDIR");
				final user = Sys.getEnv("LOCALAPPDATA");
				[(root == null ? "C:\\Windows" : root) + "\\Fonts"].concat(user == null ? [] : [user + "\\Microsoft\\Windows\\Fonts"]);
			case "Mac":
				["/System/Library/Fonts", "/Library/Fonts", Sys.getEnv("HOME") + "/Library/Fonts"];
			default:
				["/usr/share/fonts", "/usr/local/share/fonts", Sys.getEnv("HOME") + "/.local/share/fonts", Sys.getEnv("HOME") + "/.fonts"];
		}
	}

	/** The font for a family and style, or the closest one installed. **/
	public function find(family:String, bold:Bool, italic:Bool):TrueType {
		final want = family.toLowerCase();
		var match = pick(f -> f.family == want, bold, italic);
		if (match == null) {
			if (missing.indexOf(family) < 0) {
				missing.push(family);
			}
			return standIn(family, bold, italic);
		}
		return load(match);
	}

	function load(face:Face):TrueType {
		var font = loaded.get(face.path);
		if (font == null) {
			font = TrueType.load(face.path);
			loaded.set(face.path, font);
		}
		return font;
	}

	function standIn(family:String, bold:Bool, italic:Bool):TrueType {
		final key = '$family/$bold/$italic';
		var font = standIns.get(key);
		if (font == null) {
			var match:Null<Face> = null;
			for (fallback in FALLBACKS) {
				match = pick(f -> f.family == fallback, bold, italic);
				if (match != null && load(match).writes()) {
					break;
				}
				match = null;
			}
			if (match == null) {
				// None of them: any font with letters in it, one for symbols alone being no help.
				final any = Lambda.find(faces, f -> load(f).writes());
				if (any == null) {
					throw new haxe.Exception('no fonts found for "$family"');
				}
				final styled = pick(f -> f.family == any.family, bold, italic);
				match = styled != null && load(styled).writes() ? styled : any;
			}
			font = new StandIn(load(match), family, bold, italic);
			standIns.set(key, font);
		}
		return font;
	}

	function pick(test:Face->Bool, bold:Bool, italic:Bool):Null<Face> {
		var best:Null<Face> = null;
		var bestScore = -1;
		for (f in faces) {
			if (!test(f)) {
				continue;
			}
			final score = (f.bold == bold ? 2 : 0) + (f.italic == italic ? 1 : 0);
			if (score > bestScore) {
				best = f;
				bestScore = score;
			}
		}
		return best;
	}

	function scan(dir:String, depth:Int) {
		if (dir == null || !FileSystem.exists(dir) || !FileSystem.isDirectory(dir) || depth > 4) {
			return;
		}
		for (name in FileSystem.readDirectory(dir)) {
			final path = haxe.io.Path.join([dir, name]);
			final lower = name.toLowerCase();
			if (FileSystem.isDirectory(path)) {
				scan(path, depth + 1);
			} else if (StringTools.endsWith(lower, ".ttf") || StringTools.endsWith(lower, ".otf")) {
				final names = FontNames.read(path);
				if (names != null) {
					faces.push({
						path: path,
						family: names.family.toLowerCase(),
						bold: names.bold,
						italic: names.italic
					});
				}
			}
		}
	}
}

private typedef Face = {
	final path:String;
	final family:String;
	final bold:Bool;
	final italic:Bool;
}
