package;

import utest.UTest;
import haxe.Exception;

class Tests {
	public static function main() {
		UTest.run([
			new converters.SourcesTest(),
			new converters.StringCollectorTest(),
			new core.MessageTest(),
			new core.UtilsTest(),
            new ThreaderTest(),
		]);
	}
}
