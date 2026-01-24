import haxe.DynamicAccess;
import haxe.Http;
import haxe.format.JsonPrinter;
import haxe.format.JsonParser;

class Main {
	static public function main() {
		var sessionUrl = "https://api.fastmail.com/jmap/session";
		var bearerId = "fmu1-5cce4054-e612734ea90f3a978b140b51d8499287-0-e30bd4457ca4e333b2761ac4ea493982";
		
		trace("connecting");
		var jmap = new Jmap(sessionUrl, bearerId);
		trace("fetching headers");
		jmap.getSkeletonEmail();
	}
}
