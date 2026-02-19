package;

import utest.UTest;
import haxe.Exception;

class Tests {
	public static function main() {
		UTest.run([
            new ThreaderTest(),
			new core.UtilsTest()
		]);
	}
}


