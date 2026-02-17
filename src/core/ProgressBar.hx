package core;

import cpp.RawPointer;

@:include("curses.h")
@:include("term.h")
@:buildXml('<target id="haxe"><lib name="-ltermcap"/></target>')
extern class RawTermcap {
	@:native("::tgetent")
	public static function tgetent(bp:RawPointer<Void>, name:String):Int;

	@:native("::tgetnum")
	public static function tgetnum(code:String):Int;

	@:native("::tgetstr")
	public static function tgetstr(code:String, returnBuffer:String = null):String;

	@:native("::putp")
	public static function putp(text:String):Void;

	public static inline function tputstr(code:String) {
		putp(tgetstr(code));
	}
}

class Termcap {
	public var width:Int;

	public function new() {
		var term:String = untyped __cpp__('getenv("TERM")');
		RawTermcap.tgetent(null, term);
		width = RawTermcap.tgetnum("co");
	}

	public function putp(text)
		return RawTermcap.putp(text);

	public function tputstr(text)
		RawTermcap.tputstr(text);
}

class ProgressBar {
	static var chars = [" ", "▏", "▎", "▍", "▌", "▋", "▊", "▉", "█"];

	var startTime = Sys.time();
	var lastDrawTime = Sys.time();
	var termcap = new Termcap();

	public function new(title:String) {
		termcap.putp(title);
		termcap.putp("\n");
	}

	static function timeToString(seconds:Int):String {
		var s = '${seconds % 60}s';
        var minutes = Std.int(seconds / 60);
        if (minutes > 0)
        {
            s = '${minutes%60}m$s';
            var hours = Std.int(minutes / 60);
            if (hours > 0)
                s = '${hours}h$s';
        }
        return s;
	}

	public function redraw(current:Int, max:Int) {
		if (max == 0)
			return;

		var now = Sys.time();
		if ((now - lastDrawTime) < 0.5)
			return;

		var speed = current / (now - startTime);
		var remaining = (max - current) / speed;

		var text = '$current/$max ${timeToString(Std.int(remaining))}';
		var pwidth = termcap.width - text.length - 1;
		var totalPixels = Std.int(current * pwidth * 8 / max);
		var blocks = Std.int(totalPixels / 8);
		var pixels = Std.int(totalPixels % 8);

		termcap.tputstr("cr");
		termcap.tputstr("cd");
		for (i in 0...blocks)
			termcap.putp(chars[8]);
		termcap.putp(chars[pixels]);
		for (i in 0...(pwidth - blocks - 1))
			termcap.putp(" ");

		termcap.putp(text);
		lastDrawTime = now;
	}

	public function close() {
        termcap.putp("\n");
    }
}
