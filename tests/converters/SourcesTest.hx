package converters;

import utest.Assert;
import haxe.io.Bytes;

class SourcesTest extends TestCase {
	final UNICODE_STRING = "a→🚃c";

	public function testIterableSource() {
		var source = new IterableSource([1, 2, 3]);
		Assert.equals(true, source.hasNext());
		Assert.equals(1, source.next());
		Assert.equals(true, source.hasNext());
		Assert.equals(2, source.next());
		Assert.equals(true, source.hasNext());
		Assert.equals(3, source.next());
		Assert.equals(false, source.hasNext());
	}

	public function testStringSource() {
		var source = new StringSource(UNICODE_STRING);
		Assert.equals(true, source.hasNext());
		Assert.equals(97, source.next());
		Assert.equals(true, source.hasNext());
		Assert.equals(8594, source.next());
		Assert.equals(true, source.hasNext());
		Assert.equals(128643, source.next());
		Assert.equals(true, source.hasNext());
		Assert.equals(99, source.next());
		Assert.equals(false, source.hasNext());
	}

	public function testBytesSource() {
		var source = new BytesSource(Bytes.ofString(UNICODE_STRING));
		Assert.equals(true, source.hasNext());
		Assert.equals(97, source.next());
		Assert.equals(true, source.hasNext());
		Assert.equals(226, source.next());
		Assert.equals(true, source.hasNext());
		Assert.equals(134, source.next());
		Assert.equals(true, source.hasNext());
		Assert.equals(146, source.next());
		Assert.equals(true, source.hasNext());
		Assert.equals(240, source.next());
		Assert.equals(true, source.hasNext());
		Assert.equals(159, source.next());
		Assert.equals(true, source.hasNext());
		Assert.equals(154, source.next());
		Assert.equals(true, source.hasNext());
		Assert.equals(131, source.next());
		Assert.equals(true, source.hasNext());
		Assert.equals(99, source.next());
		Assert.equals(false, source.hasNext());
	}
}
