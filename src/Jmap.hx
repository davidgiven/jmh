import haxe.Json;
import haxe.DynamicAccess;
import JmapApi.MailboxData;
import core.JmapApi;

typedef Email = {
	var id:String;
	var messageId:String;
	var mailboxIds:DynamicAccess<Bool>;
	var inReplyTo:Array<String>;
	var references:Array<String>;
	var subject:String;
};

class Jmap {
	var api:JmapApi;
	var mailboxDatas = new Map<String, MailboxData>();
	var mailboxDatasByName = new Map<String, MailboxData>();

	public function new(sessionUrl:String, apiKey:String) {
		api = new JmapApi(sessionUrl, apiKey);

		var res = api.mailboxGet(["id", "name", "parentId"]);
		for (mailbox in res.list) {
			mailboxDatas[mailbox.id] = mailbox;
		}

		for (id => mailbox in mailboxDatas) {
			var name = mailbox.name;
			if (mailbox.parentId != null) {
				var p = mailboxDatas[mailbox.parentId];
				while (true) {
					name = p.name + "/" + name;
					if (p.parentId == null)
						break;
					p = mailboxDatas[p.parentId];
				}
			}
			mailboxDatasByName[name] = mailbox;
		}
	}

	public function getAllLabels():Map<String, MailboxData> {
		return mailboxDatasByName;
	}

	public function getLabelByName(name:String):Null<MailboxData> {
		return mailboxDatasByName[name];
	}

	public function getSkeletonEmail():Map<String, Email> {
		var pageSize = api.getMaxObjectsInGet();
		var position = 0;
		var queryState = null;

		var ids = new Map<String, Email>();

		while (true) {
			var res = api.emailQueryGet(position, pageSize, ["mailboxIds", "messageId", "inReplyTo", "references", "subject"], []);
			trace(res.method1.position, res.method1.total);
			if ((queryState != null) && (queryState != res.method1.queryState)) {
				trace("mail changed while downloading! restarting");
				position = 0;
				ids.clear();
			}
			queryState = res.method1.queryState;

			for (email in res.method2.list) {
				var messageIds = email.messageId;
				var messageId = (messageIds == null) ? null : messageIds[0];
				if (messageId == null)
					messageId = "fake.jmap.message.id." + email.id;
				else
					ids[messageId] = email;
			}

			if (res.method1.ids.length != pageSize)
				break;
			position += pageSize;
		}

		return ids;
	}
}
