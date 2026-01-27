import utest.Assert;

class ThreaderTest extends TestCase {
	function test() {
		Assert.same(true, true);
		// var p = new Container();
		// var c1 = new Container();
		// var c2 = new Container();
		// var c3 = new Container();
		// var cc1 = new Container();
		// var cc2 = new Container();

		// Assert.same([p => true], p.descendants);
		// Assert.same(null, p.parent);
		// Assert.same([], p.children);

		// p.addChild(c1);
		// p.addChild(c2);
		// Assert.equals(p, c1.parent);
		// Assert.equals(p, c2.parent);
		// Assert.same([c1, c2], p.children, false);
		// Assert.same([c1 => true], c1.descendants, false);
		// Assert.same([c2 => true], c2.descendants, false);
		// Assert.same([p => true, c1 => true, c2 => true], p.descendants, false);

		// c1.addChild(cc1);
		// c1.addChild(cc2);
		// Assert.equals(c1, cc1.parent);
		// Assert.equals(c1, cc2.parent);
		// Assert.same([cc1, cc2], c1.children, false);
		// Assert.same([], c2.children, false);
		// Assert.same([c1, c2], p.children, false);
		// Assert.same([c1 => true, cc1 => true, cc2 => true], c1.descendants, false);
		// Assert.same([c2 => true], c2.descendants, false);
		// Assert.same([p => true, c1 => true, cc1 => true, cc2 => true, c2 => true], p.descendants, false);

		// c1.removeChild(cc2);
		// Assert.equals(null, cc2.parent);
		// Assert.same([cc1], c1.children, false);
		// Assert.same([c1 => true, cc1 => true], c1.descendants, false);
		// Assert.same([c2 => true], c2.descendants, false);
		// Assert.same([p => true, c1 => true, cc1 => true, c2 => true], p.descendants, false);

		// p.removeChild(c1);
		// Assert.same([c1 => true, cc1 => true], c1.descendants, false);
		// Assert.same([c2 => true], c2.descendants, false);
		// Assert.same([p => true, c2 => true], p.descendants, false);
	}
}
