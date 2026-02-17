package core;

import core.Utils.min;
import core.Utils.max;
import utest.Assert;
import thx.DateTime;

using core.Utils;

class UtilsTest extends TestCase {
	function testMin() {
		Assert.same(min(5, 10), 5);
		Assert.same(min(10, 5), 5);
		Assert.same(min(5, 5), 5);
	}

	function testMax() {
		Assert.same(max(5, 10), 10);
		Assert.same(max(10, 5), 10);
		Assert.same(max(5, 5), 5);
	}

	function testParseLiberalDateTime() {
		Assert.same(("  Sat, 14 Jan 2026 04:13:53 -0800 (PST) ").parseLiberalDateTime(), DateTime.fromString("2026-01-14T04:13:53-08:00").utc);
		Assert.same(("  Sat, 14 Feb 2026 04:13:53 -0800 (PST) ").parseLiberalDateTime(), DateTime.fromString("2026-02-14T04:13:53-08:00").utc);
		Assert.same(("  Sat, 14 Mar 2026 04:13:53 -0800 (PST) ").parseLiberalDateTime(), DateTime.fromString("2026-03-14T04:13:53-08:00").utc);
		Assert.same(("  Sat, 14 Apr 2026 04:13:53 -0800 (PST) ").parseLiberalDateTime(), DateTime.fromString("2026-04-14T04:13:53-08:00").utc);
		Assert.same(("  Sat, 14 May 2026 04:13:53 -0800 (PST) ").parseLiberalDateTime(), DateTime.fromString("2026-05-14T04:13:53-08:00").utc);
		Assert.same(("  Sat, 14 Jun 2026 04:13:53 -0800 (PST) ").parseLiberalDateTime(), DateTime.fromString("2026-06-14T04:13:53-08:00").utc);
		Assert.same(("  Sat, 14 Jul 2026 04:13:53 -0800 (PST) ").parseLiberalDateTime(), DateTime.fromString("2026-07-14T04:13:53-08:00").utc);
		Assert.same(("  Sat, 14 Aug 2026 04:13:53 -0800 (PST) ").parseLiberalDateTime(), DateTime.fromString("2026-08-14T04:13:53-08:00").utc);
		Assert.same(("  Sat, 14 Sep 2026 04:13:53 -0800 (PST) ").parseLiberalDateTime(), DateTime.fromString("2026-09-14T04:13:53-08:00").utc);
		Assert.same(("  Sat, 14 Oct 2026 04:13:53 -0800 (PST) ").parseLiberalDateTime(), DateTime.fromString("2026-10-14T04:13:53-08:00").utc);
		Assert.same(("  Sat, 14 Nov 2026 04:13:53 -0800 (PST) ").parseLiberalDateTime(), DateTime.fromString("2026-11-14T04:13:53-08:00").utc);
		Assert.same(("  Sat, 14 Dec 2026 04:13:53 -0800 (PST) ").parseLiberalDateTime(), DateTime.fromString("2026-12-14T04:13:53-08:00").utc);

		Assert.same("  Sat, 14 Dec 2026 04:13:53 +0800 (PST) ".parseLiberalDateTime(), DateTime.fromString("2026-12-14T04:13:53+08:00").utc);
		Assert.same("  Sat, 14 Dec 2026 04:13:53 +0830 (PST) ".parseLiberalDateTime(), DateTime.fromString("2026-12-14T04:13:53+08:30").utc);

		Assert.same("Sat, 14 Dec 2026 04:13:53 +0830 (PST)".parseLiberalDateTime(), DateTime.fromString("2026-12-14T04:13:53+08:30").utc);

		Assert.same("2019.02.05-00.13.14".parseLiberalDateTime(), DateTime.fromString("2019-02-05T00:13:14Z").utc);

		Assert.same("Tue, 12 04 2016 10:24:30Z".parseLiberalDateTime(), DateTime.fromString("2016-04-12T10:24:30Z").utc);
		Assert.same("Tue, 12 04 2016 10:24:30".parseLiberalDateTime(), DateTime.fromString("2016-04-12T10:24:30Z").utc);
	}
}
