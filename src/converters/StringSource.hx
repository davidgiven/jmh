package converters;

import haxe.io.Eof;

class StringSource extends IteratorSource<Int> {
	public function new(s:String) {
		super(new UnicodeString(s).iterator());
	}
}
