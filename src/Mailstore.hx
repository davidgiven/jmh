import Sqlite.SqliteDatabase;
import JmapApi.JmapException;
import JmapApi.Address;
import thx.Set;
import haxe.Json;

using thx.Iterators;

class Mailstore {
	var db:SqliteDatabase;
	var api:JmapApi;

	public function new(databaseFile:String, sessionUrl:String, apiKey:String) {
		db = Sqlite.open(databaseFile);
		api = new JmapApi(sessionUrl, apiKey);
		initialiseDatabase();
	}

	public function sync() {
		var syncToken = getVariable("syncToken");

		trace('fetching list of new/changed messages');
		try {
			while (true) {
				var res = api.emailChanges({
					sinceState: syncToken
				});

				withTransaction(() -> {
					addEmails(res.created);
					deleteEmails(res.destroyed);
					resyncEmails(res.updated);

					setVariable("syncToken", syncToken);
				});

				if (!res.hasMoreChanges)
					break;
			}
		} catch (e:JmapException) {
			if (e.type == "cannotCalculateChanges")
				fullSync();
		}

		trace('downloading messages');

		while (true) {
			var finished = false;
			withTransaction(() -> {
				var total = db.sqlStatement("SELECT COUNT(*) AS count FROM messages")
					.executeSimpleQuery()
					.get("count")
					.toInt();
				var remaining = db.sqlStatement("SELECT COUNT(*) AS count FROM messages WHERE downloaded = 0")
					.executeSimpleQuery()
					.get("count")
					.toInt();
				var ids = db.sqlStatement("SELECT jmapId FROM messages WHERE downloaded = 0 LIMIT ?")
					.bindInt(1, 10) // api.getMaxObjectsInGet())
					.executeQuery()
					.map((i) -> i.get("jmapId").toString());
				trace('$remaining/$total');
				if (ids.length == 0) {
					finished = true;
					return;
				}

				var res = api.emailGet({
					ids: ids,
					properties: [
						"messageId",
						"inReplyTo",
						"references",
						"sender",
						"from",
						"to",
						"cc",
						"bcc",
						"subject",
						"sentAt",
						"headers",
					],
					bodyProperties: []
				});

				var addMessageStmt = db.sqlStatement('UPDATE messages SET 
						messageId = :messageId,
						senderJson = :senderJson,
						inReplyToJson = :inReplyToJson,
						referencesJson = :referencesJson,
						subject = :subject,
						sentAt = :sentAt,
						headersJson = :headersJson,
						downloaded = 1
					WHERE
						jmapId = :jmapId
					');

				function addAddresses(table:String, addresses:Null<Array<Address>>) {
					var stmt = db.sqlStatement('INSERT OR REPLACE INTO addresses VALUES (NULL, :email, :name)');
					if (addresses != null)
						for (address in addresses) {
							stmt.reset()
								.bindStringNamed(":name", address.name)
								.bindStringNamed(":email", address.email)
								.executeQuery();
						}
				}

				for (message in res.list) {
					var messageId:String = message.messageId[0];
					var res = addMessageStmt.reset()
						.bindStringNamed(':messageId', messageId)
						.bindStringNamed(':senderJson', Json.stringify(message.sender))
						.bindStringNamed(':inReplyToJson', Json.stringify(message.inReplyTo))
						.bindStringNamed(':referencesJson', Json.stringify(message.references))
						.bindStringNamed(':subject', message.subject)
						.bindStringNamed(':sentAt', message.sentAt)
						.bindStringNamed(':headersJson', Json.stringify(message.headers))
						.bindStringNamed(':jmapId', message.id)
						.executeSimpleQuery();

					addAddresses("from", message.from);
					addAddresses("to", message.to);
					addAddresses("cc", message.cc);
					addAddresses("bcc", message.bcc);
				}
			});

			if (finished)
				break;
		}
	}

	private function fullSync() {
		trace('full sync required');

		var startState:String = api.emailGet({
			ids: []
		}).state;

		var res = api.emailQuery({
			position: 0,
			collapseThreads: false,
		});
		if (res.limit != null)
			throw "Partial response received in full sync --- this isn't supported yet";

		withTransaction(() -> {
			db.executeSql("DELETE FROM messages");
			addEmails(res.ids);

			setVariable("syncToken", startState);
		});
	}

	private function addEmails(ids:Iterable<String>) {
		var insStmt = db.sqlStatement("INSERT INTO messages (jmapId, downloaded) VALUES (?, 0)");
		for (id in ids)
			insStmt.reset().bindString(1, id).executeSimpleQuery();
	}

	private function deleteEmails(ids:Iterable<String>) {
		var delStmt = db.sqlStatement("DELETE FROM messages WHERE jmapId = ?");
		for (id in ids)
			delStmt.reset().bindString(1, id).executeSimpleQuery();
	}

	private function resyncEmails(ids:Iterable<String>) {
		var delStmt = db.sqlStatement("UPDATE messages SET downloaded = 0 WHERE jmapId = ?");
		for (id in ids)
			delStmt.reset().bindString(1, id).executeSimpleQuery();
	}

	public function initialiseDatabase():Void {
		db.executeSql('PRAGMA encoding = "UTF-8"');
		db.executeSql('PRAGMA synchronous = OFF');
		db.executeSql('PRAGMA foreign_keys = ON');
		db.executeSql('PRAGMA temp_store = MEMORY');
		withTransaction(() -> {
			db.executeSql('
				CREATE TABLE IF NOT EXISTS variables (
					name TEXT PRIMARY KEY,
					value TEXT
				)
            ');

			db.executeSql('
				CREATE TABLE IF NOT EXISTS messages (
					jmapId TEXT PRIMARY KEY,
					messageId TEXT,
					senderJson TEXT,
					inReplyToJson TEXT,
					referencesJson TEXT,
					subject TEXT,
					sentAt TEXT,
					headersJson TEXT,
					downloaded INTEGER DEFAULT 0
				)
            ');
			db.executeSql('
				CREATE VIRTUAL TABLE IF NOT EXISTS messageData USING FTS4(
					subject TEXT,
					body TEXT
				)
            ');
			db.executeSql('
				CREATE TABLE IF NOT EXISTS labels (
					labelId TEXT PRIMARY KEY,
					name TEXT UNIQUE
				)
            ');
			db.executeSql('CREATE INDEX IF NOT EXISTS labelsByName ON labels(name)');
			db.executeSql('
				CREATE TABLE IF NOT EXISTS labelMap (
					jmapId TEXT,
					labelId TEXT
				)
            ');
			db.executeSql('CREATE INDEX IF NOT EXISTS labelMapByMessage ON labelMap(jmapId)');
			db.executeSql('CREATE INDEX IF NOT EXISTS labelMapByLabel ON labelMap(labelId)');

			db.executeSql('
				CREATE TABLE IF NOT EXISTS addresses (
					addressId INTEGER PRIMARY KEY,
					email TEXT UNIQUE,
					name NULLABLE TEXT
				)
			');
			db.executeSql('CREATE INDEX IF NOT EXISTS addressesByEmail ON addresses(email)');

			for (kind in ["from", "to", "cc", "bcc"]) {
				db.executeSql('
					CREATE TABLE IF NOT EXISTS ${kind}Map (
						jmapId REFERENCES messages(jmapId) ON DELETE CASCADE,
						addressId REFERENCES addresses(addressId) ON DELETE CASCADE
					)
				');
				db.executeSql('CREATE INDEX IF NOT EXISTS ${kind}MapByJmapId ON ${kind}Map(jmapId)');
			}
		});
	}

	public function setVariable(name:String, value:String):Void {
		db.sqlStatement('INSERT OR REPLACE INTO variables (name, value) VALUES (?, ?)')
			.bindString(1, name)
			.bindString(2, value)
			.executeSimpleQuery();
	}

	public function getVariable(name:String):Null<String> {
		var it = db.sqlStatement('SELECT value FROM variables WHERE name = ?').bindString(1, name).executeQuery();
		if (it.hasNext())
			return it.next().get("value").toString();
		return null;
	}

	public function withTransaction<T>(callback:() -> T):T {
		db.executeSql("BEGIN");
		try {
			var result = callback();
			db.executeSql("COMMIT");
			return result;
		} catch (d) {
			db.executeSql("ROLLBACK");
			throw d;
		}
	}
}
