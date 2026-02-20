package core;

import thx.DateTime;
import thx.DateTimeUtc;
import thx.Time;
import thx.Error;
import haxe.io.Input;
import haxe.io.Eof;
import haxe.io.BytesData;

using StringTools;

macro function max(a, b)
	return macro @:pos(a.pos) {
		var a = $a;
		var b = $b;
		(a > b) ? a : b;
	}

macro function min(a, b)
	return macro @:pos(a.pos) {
		var a = $a;
		var b = $b;
		(a < b) ? a : b;
	}

class Utils {
	private static var fromMonths = [
		"Jan" => 1,
		"Feb" => 2,
		"Mar" => 3,
		"Apr" => 4,
		"May" => 5,
		"Jun" => 6,
		"Jul" => 7,
		"Aug" => 8,
		"Sep" => 9,
		"Oct" => 10,
		"Nov" => 11,
		"Dec" => 12
	];

	private static var toMonths = [for (name => index in fromMonths) index => name];

	private static var toDays = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];

	public static function parseLiberalDateTime(s:String):DateTimeUtc {
		s = s.ltrim().trim();
		var pattern = ~/^[^,]*,\s+(\d+)\s+(\w+)\s+(\d+)\s+(\d+):(\d+):(\d+)\s+([-+])(\d\d)(\d\d)/;
		if (pattern.match(s)) {
			var day = Std.parseInt(pattern.matched(1));
			var month = fromMonths[pattern.matched(2)];
			var year = Std.parseInt(pattern.matched(3));
			var hour = Std.parseInt(pattern.matched(4));
			var minute = Std.parseInt(pattern.matched(5));
			var second = Std.parseInt(pattern.matched(6));
			var tzsign = pattern.matched(7);
			var tzhour = Std.parseInt(pattern.matched(8));
			var tzmin = Std.parseInt(pattern.matched(9));

			var tzoffset = Time.fromMinutes(tzhour * 60 + tzmin);
			if (tzsign == "-")
				tzoffset = -tzoffset;

			var d:DateTime = DateTime.create(year, month, day, hour, minute, second, 0, tzoffset);
			return d.utc;
		}

		pattern = ~/^[^,]*,\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+):(\d+):(\d+)Z?/;
		if (pattern.match(s)) {
			var day = Std.parseInt(pattern.matched(1));
			var month = Std.parseInt(pattern.matched(2));
			var year = Std.parseInt(pattern.matched(3));
			var hour = Std.parseInt(pattern.matched(4));
			var minute = Std.parseInt(pattern.matched(5));
			var second = Std.parseInt(pattern.matched(6));

			return DateTimeUtc.create(year, month, day, hour, minute, second);
		}

		pattern = ~/^(\d+)\.(\d+)\.(\d+)-(\d+)\.(\d+)\.(\d+)/;
		if (pattern.match(s)) {
			var year = Std.parseInt(pattern.matched(1));
			var month = Std.parseInt(pattern.matched(2));
			var day = Std.parseInt(pattern.matched(3));
			var hour = Std.parseInt(pattern.matched(4));
			var minute = Std.parseInt(pattern.matched(5));
			var second = Std.parseInt(pattern.matched(6));
			return DateTimeUtc.create(year, month, day, hour, minute, second);
		}

		/* Fixup if this date doesn't seem to have a timezone. */
		if (!s.contains("+") && !s.contains("-") && !s.endsWith("Z"))
			s = s + "Z";

		return DateTime.fromString(s).utc;
	}

	public static function parseDateTime(...times:String):Null<DateTimeUtc> {
		for (s in times) {
			try {
				return DateTimeUtc.fromString(s);
			} catch (e:thx.Error) {
				/* swallow */
			}
		}
		return null;
	}

	public static function toCTime(time:DateTimeUtc) {
		var dom = Std.string(time.day).lpad(" ", 2);
		var hour = Std.string(time.hour).lpad("0", 2);
		var minute = Std.string(time.minute).lpad("0", 2);
		var second = Std.string(time.second).lpad("0", 2);
		return '${toDays[time.dayOfWeek]} ${toMonths[time.month]} $dom $hour:$minute:$second ${time.year}';
	}

	public static function lines(input:Input):Iterator<String> {
		var line = null;

		function readLine() {
			try {
				line = input.readLine();
			} catch (e:Eof) {
				line = null;
			}
		}
		readLine();

		return {
			hasNext: () -> line != null,
			next: () -> {
				var prevLine = line;
				readLine();
				return prevLine;
			}
		}
	};

	public static function indexOf(bytes:BytesData, value:Int, pos:Int = 0) {
		var length = bytes.length;
		while (pos != length) {
			if (bytes[pos] == value)
				return pos;
			pos++;
		}
		return -1;
	}
}
