package converters;

import utest.Assert;

class StringCollectorTest extends TestCase {
	var TEST_DATA = 'String 1
   String 2
String 3
';

	public function testReadString() {
		var collector = new StringCollector(new StringSource(TEST_DATA));
		Assert.equals(false, collector.isEof());
		Assert.equals("String 1", collector.readLine());
		Assert.equals(false, collector.isEof());
		Assert.equals("   String 2", collector.readLine());
		Assert.equals(false, collector.isEof());
		Assert.equals("String 3", collector.readLine());
		Assert.equals(true, collector.isEof());
		Assert.equals("", collector.readLine());
		Assert.equals(true, collector.isEof());
	}

	public function testSkipWhitespace() {
		var collector = new StringCollector(new StringSource(TEST_DATA));
		collector.skipWhitespace();
		Assert.equals("String 1", collector.readLine());
		collector.skipWhitespace();
		Assert.equals("String 2", collector.readLine());
		collector.skipWhitespace();
		Assert.equals("String 3", collector.readLine());
	}

	public function testReadUntilChar() {
		var collector = new StringCollector(new StringSource(TEST_DATA));
		Assert.equals("Str", collector.readUntilChar("r".charCodeAt(0)));
		Assert.equals("ing 1", collector.readUntilChar("r".charCodeAt(0)));
	}

	public function testPeek() {
		var collector = new StringCollector(new StringSource("a"));
		Assert.equals(97, collector.peek());
		Assert.equals(97, collector.read());
		Assert.equals(0, collector.peek());
	}
}
