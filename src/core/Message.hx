package core;

import haxe.io.Bytes;
import haxe.io.BytesBuffer;
import haxe.Exception;
import converters.StringCollector;
import converters.BytesSource;

using StringTools;
using core.Utils;
using thx.Iterators;

typedef Header = {
	name:String,
	value:String
}

class Message {
	static final COLON:Int = ":".code;

	var headers = new Array<Header>();
	var content:Bytes;

	public function new(bytes:Bytes) {
		var sc = new StringCollector(new BytesSource(bytes));

		/* Read headers. */

		while (true) {
			var value;
			var name = sc.readUntilChar(COLON);
			if (!name.endsWith(":")) {
				if (name.length == 0)
					break;
				value = name;
				name = "X-Bad-Header";
			} else {
				name = name.substr(0, name.length-1);
				sc.skipWhitespace();
				var sb = new StringBuf();
				while (true) {
					sb.add(sc.readLine());
					if (sc.peek() != 32)
						break;
					sb.addChar(10);
				}
				value = sb.toString();
			}

			headers.push({name: name, value: value});
		}

		content = sc.getRemainingAsBytes();
	}

	public function getHeaders()
		return headers;

	public function getContent()
		return content;
}
