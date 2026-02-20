package converters;

import haxe.Exception;
import haxe.io.Bytes;

class MultipleLookaheadException extends Exception {
	public function new() {
		super("multiple lookahead in StringCollector");
	}
}

class StringCollector {
	var source:Source<Int>;
	var next = -1;

	public function new(source:Source<Int>) {
		this.source = source;
	}

	public inline function read():Int {
		if (next == -1) {
			if (source.hasNext())
				return source.next();
			return 0;
		}
		var i = next;
		next = -1;
		return i;
	}

	public inline function unread(i:Int) {
		if (next == -1)
			next = i;
		else
			throw new MultipleLookaheadException();
	}

	public inline function peek():Int {
		var i = read();
		unread(i);
		return i;
	}

	public function isEof():Bool {
		if (next != -1)
			return false;
		return !source.hasNext();
	}

	public function readLine():String {
		var sb = new StringBuf();
		while (source.hasNext()) {
			var i = read();
			if (i == 10)
				break;
			if (i == 13)
				continue;
			sb.addChar(i);
		}
		return sb.toString();
	}

	public function readUntilChar(c:Int):String {
		var sb = new StringBuf();
		while (source.hasNext()) {
			var i = read();
			if (i == 10)
				break;
			if (i == 13)
				continue;
			sb.addChar(i);
			if (i == c)
				break;
		}
		return sb.toString();
	}

	public function skipWhitespace() {
		while (source.hasNext()) {
			var i = read();
			if ((i != 32) && (i != 9)) {
				unread(i);
				return;
			}
		}
	}

	public function getRemainingAsBytes() {
		var a = new Array();
		while (source.hasNext())
			a.push(source.next());

		var b = Bytes.alloc(a.length);
		var bd = b.getData();
		for (i in 0...a.length)
			bd[i] = a[i];

		return b;
	}
}
