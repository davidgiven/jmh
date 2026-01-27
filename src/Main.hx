import haxe.DynamicAccess;
import haxe.Http;
import haxe.Json;
import haxe.Serializer;
import haxe.Unserializer;
import sys.io.File;
import Jmap.Email;

class Main {
	static public function main() {
		var sessionUrl = "https://api.fastmail.com/jmap/session";
		var bearerId = "fmu1-5cce4054-e612734ea90f3a978b140b51d8499287-0-e30bd4457ca4e333b2761ac4ea493982";

		// trace("connecting");
		// var jmap = new Jmap(sessionUrl, bearerId);
		// trace("fetching headers");
		// var mail = jmap.getSkeletonEmail();

		// trace("saving");
		// sys.io.File.saveContent("out.dat", Serializer.run(mail));

		trace("loading");
		var mail:Map<String, Email> = Unserializer.run(File.getContent("out.dat"));

		var threads = Threader.run(mail);
		for (id => thread in threads)
			trace(id, " -> ", thread.messageIds.length);
	}
}
