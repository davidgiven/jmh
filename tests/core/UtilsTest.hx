package core;

import core.Utils.min;
import core.Utils.max;
import utest.Assert;
import thx.DateTime;
import thx.DateTimeUtc;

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

	function testDateFormatter() {
		Assert.same("Mon Jan  5 12:13:53 2026", DateTimeUtc.fromString("2026-01-05T04:13:53-08:00").toCTime());
		Assert.same("Tue Jan  6 12:13:53 2026", DateTimeUtc.fromString("2026-01-06T04:13:53-08:00").toCTime());
		Assert.same("Wed Jan  7 12:13:53 2026", DateTimeUtc.fromString("2026-01-07T04:13:53-08:00").toCTime());
		Assert.same("Thu Jan  8 12:13:53 2026", DateTimeUtc.fromString("2026-01-08T04:13:53-08:00").toCTime());
		Assert.same("Fri Jan  9 12:13:53 2026", DateTimeUtc.fromString("2026-01-09T04:13:53-08:00").toCTime());
		Assert.same("Sat Jan 10 12:13:53 2026", DateTimeUtc.fromString("2026-01-10T04:13:53-08:00").toCTime());
		Assert.same("Sun Jan 11 12:13:53 2026", DateTimeUtc.fromString("2026-01-11T04:13:53-08:00").toCTime());

		Assert.same("Sun Jan 11 12:13:53 2026", DateTimeUtc.fromString("2026-01-11T04:13:53-08:00").toCTime());
		Assert.same("Wed Feb 11 12:13:53 2026", DateTimeUtc.fromString("2026-02-11T04:13:53-08:00").toCTime());
		Assert.same("Wed Mar 11 12:13:53 2026", DateTimeUtc.fromString("2026-03-11T04:13:53-08:00").toCTime());
		Assert.same("Sat Apr 11 12:13:53 2026", DateTimeUtc.fromString("2026-04-11T04:13:53-08:00").toCTime());
		Assert.same("Mon May 11 12:13:53 2026", DateTimeUtc.fromString("2026-05-11T04:13:53-08:00").toCTime());
		Assert.same("Thu Jun 11 12:13:53 2026", DateTimeUtc.fromString("2026-06-11T04:13:53-08:00").toCTime());
		Assert.same("Sat Jul 11 12:13:53 2026", DateTimeUtc.fromString("2026-07-11T04:13:53-08:00").toCTime());
		Assert.same("Tue Aug 11 12:13:53 2026", DateTimeUtc.fromString("2026-08-11T04:13:53-08:00").toCTime());
		Assert.same("Fri Sep 11 12:13:53 2026", DateTimeUtc.fromString("2026-09-11T04:13:53-08:00").toCTime());
		Assert.same("Sun Oct 11 12:13:53 2026", DateTimeUtc.fromString("2026-10-11T04:13:53-08:00").toCTime());
		Assert.same("Wed Nov 11 12:13:53 2026", DateTimeUtc.fromString("2026-11-11T04:13:53-08:00").toCTime());
		Assert.same("Fri Dec 11 12:13:53 2026", DateTimeUtc.fromString("2026-12-11T04:13:53-08:00").toCTime());
	}
}
