import JmapApi.Mailbox;

class Jmap {
	var api:JmapApi;
	var mailboxes = new Map<String, Mailbox>();

	public function new(sessionUrl:String, apiKey:String) {
		api = new JmapApi(sessionUrl, apiKey);

		var res = api.mailboxGet(["id", "name", "parentId"]);
		for (mailbox in res.list) {
			mailboxes[mailbox.id] = mailbox;
		}

		for (id => mailbox in mailboxes) {
			if (mailbox.parentId == null)
				trace(id, mailbox.name);
		}
	}
}
