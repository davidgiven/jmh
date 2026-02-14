import haxe.DynamicAccess;
import haxe.Http;
import haxe.Json;
import haxe.Serializer;
import haxe.Unserializer;
import sys.io.File;
import thx.Set;
import core.Mailstore;

class Main {
	static public function main() {
		var sessionUrl = "https://api.fastmail.com/jmap/session";
		var bearerId = "fmu1-5cce4054-e612734ea90f3a978b140b51d8499287-0-e30bd4457ca4e333b2761ac4ea493982";

		var mailStore = new Mailstore("mail.db", sessionUrl, bearerId);
		mailStore.sync();

		// trace("connecting");
		// var jmap = new Jmap(sessionUrl, bearerId);

		// var mail:Map<String, Email>;
		// if (false) {
		// 	trace("fetching headers");
		// 	mail = jmap.getSkeletonEmail();

		// 	trace("saving");
		// 	sys.io.File.saveContent("out.dat", Serializer.run(mail));
		// } else {
		// 	trace("loading");
		// 	mail = Unserializer.run(File.getContent("out.dat"));
		// }

		// var threadById = Threader.run(mail);
		// var threads:Map<Thread, Bool> = [for (id => thread in threadById) thread => true];

		// var selfLabelId = jmap.getLabelByName("Self").id;
		// var transientLabelId = jmap.getLabelByName("Transient").id;

		// for (thread => _ in threads) {
		// 	var allLabels = Set.createString();
		// 	for (msgId in thread.messageIds) {
		// 		var email = mail[msgId];
		// 		if (email != null)
		// 			allLabels.pushMany(email.mailboxIds.keys());
		// 	}

		// 	if (allLabels.exists(transientLabelId) && allLabels.exists(selfLabelId)) {
		// 		// This thread needs to have the Transient label stripped off.
		// 		var emailsInThread = [for (msgId in thread.messageIds) mail[msgId]];
		// 		trace("marking messages non-transient", emailsInThread.length);
		// 	}
		// }
	}
}
