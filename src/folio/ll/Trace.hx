package folio.ll;

/** FOLIO_TRACE=1 prints each call that decides what a report produces, to stderr. **/
class Trace {
	/** What whoever runs the program has to know without asking for it: a report that is not set as its layout says. **/
	public static dynamic function tell(what:String) {
		Sys.stderr().writeString('folio: $what\n');
	}

	static var on:Null<Bool> = null;

	public static function log(what:String, detail:String, result:Int) {
		if (on == null) {
			final v = Sys.getEnv("FOLIO_TRACE");
			on = v != null && v != "" && v != "0";
		}
		if (on) {
			Sys.stderr().writeString('folio: $what $detail -> $result\n');
		}
	}
}
