package converters;

import haxe.io.Bytes;
import haxe.io.BytesData;
import haxe.io.Eof;

class BytesSource implements Source<Int> {
	var data:BytesData;
	var pos = 0;

	public function new(bytes:Bytes) {
		this.data = bytes.getData();
	}

	public function hasNext():Bool
		return pos != data.length;

	public function next():Int {
		if (pos == data.length)
			throw new Eof();

		return data[pos++];
	}
}
