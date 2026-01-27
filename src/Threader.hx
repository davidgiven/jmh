import haxe.DynamicAccess;
import haxe.Http;
import haxe.Json;
import haxe.Serializer;
import haxe.Unserializer;
import sys.io.File;
import Jmap.Email;
import haxe.Json;

typedef Message = {
	var email:Null<Email>;
	var id:String;
	var parent:Null<Message>;
}

private function max(a, b) {
	if (a>b)
		return a;
	return b;
}

class Threader {
	static public function run(mail:Map<String, Email>):Map<String, Thread> {
		trace("threading");
		var idTable = new Map<String, Message>();
		function getMessage(id:String):Message {
			var message = idTable[id];
			if (message == null) {
				idTable[id] = message = {
					email: null,
					id: id,
					parent: null,
				};
				message.id = id;
			}
			return message;
		}

		function isParent(haystack:Message, needle:Message):Bool {
			var p = haystack;
			while (p != null) {
				if (p == needle)
					return true;
				p = p.parent;
			}
			return false;
		}

		var count = 0;
		for (id => email in mail) {
			var references:Array<String> = [];
			if (email.references != null)
				references = [for (ref in email.references) if (validMessageId(ref)) ref];
			if (email.inReplyTo != null) {
				var c = email.inReplyTo[0];
				if ((c != null) && validMessageId(c))
					references.push(c);
			}
			references.remove(id);

			var message = getMessage(id);
			message.email = email;

			var message = getMessage(id);
			message.email = email;

			if (references != null) {
				var prev = null;
				for (ref in references) {
					var c = getMessage(ref);
					if ((prev != null) && (c != prev) && !isParent(c, prev) && !isParent(prev, c))
						c.parent = prev;
					prev = c;
				}
			}

			count++;
		}

		trace("collating");
		var threadById = new Map<String, Thread>();
		var threadCount = 0;
		for (id => message in idTable) {
			if (message.parent == null)
			{
				threadById[id] = new Thread();
				threadCount++;
			}
		}

		for (id => message in idTable) {
			var p = message;
			while (p.parent != null)
				p = p.parent;

			var thread = threadById[p.id];
			thread.messageIds.push(id);
			threadById[id] = thread;
		}

		var maxThreadSize = 0;
		for (id => thread in threadById)
			maxThreadSize = max(maxThreadSize, thread.messageIds.length);

		trace("found " + threadCount + " threads in " + count + " messages");
		trace("longest thread is "+maxThreadSize);
		return threadById;
	}

	static function validMessageId(msgId:String):Bool {
		if (msgId.indexOf("@") != -1)
			return true;
		// trace("msgid '" + msgId + "' probably isn't valid");
		return false;
	}
}
