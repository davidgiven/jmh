package core;

import core.JmapApi.Address;
import core.JmapApi.JmapException;
import core.JmapApi;
import core.Sqlite.Sqlite3;
import core.Sqlite.SqliteDatabase;
import core.Sqlite.SqliteException;
import core.Sqlite.SqliteStatement;
import haxe.DynamicAccess;
import haxe.Exception;
import haxe.Json;
import haxe.zip.Compress;
import core.Utils.min;
import core.Utils.parseDateTime;
import thx.DateTimeUtc;

using thx.Iterators;

class Mailstore {
	var db:SqliteDatabase;
	var api:Null<JmapApi>;

	public function new(databaseFile:String) {
		db = Sqlite.open(databaseFile);
	}

	public function connect() {
		var url = getVariable("serverUrl");
		var apiKey = getVariable("apiKey");
		api = new JmapApi(url, apiKey);
	}

	public function close() {
		db.close();
	}

	public function sync() {
		var syncToken = getVariable("syncToken");

		trace('connecting to server');
		connect();
		trace('fetching labels');
		syncLabels();
		trace('fetching list of new/changed messages');
		try {
			while (true) {
				var res = api.emailChanges({
					sinceState: syncToken
				});

				withTransaction(() -> {
					trace('new email: ${res.created.length}');
					addEmails(res.created);
					trace('deleted email: ${res.destroyed.length}');
					deleteEmails(res.destroyed);
					trace('changed email: ${res.updated.length}');
					resyncEmails(res.updated);

					syncToken = res.newState;
					setVariable("syncToken", syncToken);
				});

				if (!res.hasMoreChanges)
					break;
			}
		} catch (e:JmapException) {
			if (e.type == "cannotCalculateChanges")
				initialSync();
		}

		syncSkeletons();
		syncBlobs();
	}

	private function syncLabels() {
		var res = api.mailboxGet({
			properties: ["id", "name", "parentId"]
		});
		trace('seen ${res.list.length} labels');

		var mailboxDatas = new Map<String, MailboxData>();
		var mailboxDatasByName = new Map<String, MailboxData>();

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

		var addLabelStmt = db.sqlStatement('
					INSERT INTO labels (labelId, parentLabelId, name) VALUES (:labelId, :parentLabelId, :name)
					ON CONFLICT(labelId) DO
						UPDATE SET name = :name, parentLabelId = :parentLabelId
					');
		withTransaction(() -> {
			for (name => mailbox in mailboxDatasByName)
				addLabelStmt.reset()
					.bindStringNamed(":labelId", mailbox.id)
					.bindStringNamed(":parentLabelId", mailbox.parentId)
					.bindStringNamed(":name", name)
					.executeStatement();
		});
	}

	private function initialSync() {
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
		trace('new emails = ${res.ids.length}');
	}

	private function syncSkeletons():Void {
		var progressBar = new ProgressBar("Downloading message skeletons");
		var total = db.sqlStatement("SELECT COUNT(*) AS count FROM messages WHERE downloaded = 0")
			.executeSimpleQuery()
			.get("count")
			.toInt();

		var addMessageStmt = db.sqlStatement('
					UPDATE messages SET 
						messageId = :messageId,
						senderId = (SELECT addressId FROM addresses WHERE email = :senderEmail),
						inReplyToJson = :inReplyToJson,
						referencesJson = :referencesJson,
						sentAt = :sentAt,
						receivedAt = :receivedAt,
						headersJson = :headersJson,
						blobId = :blobId,
						downloaded = 1
					WHERE
						jmapId = :jmapId
					');
		var addMessageDataStmt = db.sqlStatement('
					INSERT OR REPLACE INTO messageText (rowid, subject, textBody)
					VALUES (
						(SELECT rowId FROM messages WHERE jmapId = :jmapId),
						:subject, :textBody)
					');
		var removeLabelMapStmt = db.sqlStatement('
					DELETE FROM labelMap WHERE jmapId = :jmapId
					');
		var addLabelMapStmt = db.sqlStatement('
					INSERT INTO labelMap (jmapId, labelId) VALUES (:jmapId, :labelId)
					');
		var addressInsertStmt = db.sqlStatement('
					INSERT INTO addresses (email, name) VALUES (:email, :name)
					ON CONFLICT(email) DO
						UPDATE SET email = :email, name = :name
					');

		while (true) {
			var remaining = db.sqlStatement("SELECT COUNT(*) AS count FROM messages WHERE downloaded = 0")
				.executeSimpleQuery()
				.get("count")
				.toInt();
			var ids = db.sqlStatement("SELECT jmapId FROM messages WHERE downloaded = 0 LIMIT ?")
				.bindInt(1, min(1000, api.getMaxObjectsInGet()))
				.executeQuery()
				.map((i) -> i.get("jmapId").toString());

			progressBar.redraw(total - remaining, total);

			if (ids.length == 0)
				return;

			var res = api.emailGet({
				ids: ids,
				properties: [
					"bcc",
					"blobId",
					"bodyValues",
					"cc",
					"from",
					"header:Date",
					"headers",
					"inReplyTo",
					"mailboxIds",
					"messageId",
					"receivedAt",
					"references",
					"sender",
					"sentAt",
					"subject",
					"textBody",
					"to",
				],
				fetchTextBodyValues: true,
			});

			withTransaction(() -> {
				function addAddresses(jmapId:String, table:String, addresses:Null<Array<Address>>) {
					var mapInsertStmt = db.sqlStatement('
						INSERT INTO ${table}Map (jmapId, addressId)
							VALUES (:jmapId,
								(SELECT addressId FROM addresses WHERE email = :email))');
					if (addresses != null)
						for (address in addresses) {
							addressInsertStmt.reset()
								.bindStringNamed(":name", address.name)
								.bindStringNamed(":email", address.email)
								.executeStatement();
							mapInsertStmt.reset()
								.bindStringNamed(":jmapId", jmapId)
								.bindStringNamed(":email", address.email)
								.executeStatement();
						}
				}

				for (message in res.list) {
					var bodyValues:DynamicAccess<Dynamic> = message.bodyValues;
					var bodyParts = [];
					for (part in (message.textBody : Array<Dynamic>)) {
						var value = bodyValues[part.partId]?.value;
						if (value != null)
							bodyParts.push(value);
					}
					var textBody = bodyParts.join("\n");

					var messageId:Null<String> = (message.messageId != null) ? message.messageId[0] : null;
					if (messageId == null)
						messageId = message.id;

					var sender:Address = null;
					if (message.sender != null)
						sender = message.sender[0];
					if ((sender == null) && (message.from != null))
						sender = message.from[0];
					if (sender == null)
						sender = {name: 'Malformed sender', email: 'malformed@invalid.com'};
					addressInsertStmt.reset()
						.bindStringNamed(":name", sender.name)
						.bindStringNamed(":email", sender.email)
						.executeStatement();

					var sentAt:Null<DateTimeUtc> = parseDateTime(message.sentAt, message.receivedAt);
					if (sentAt == null)
						throw 'couldn\'t parse "${message.sentAt}" "${message.receivedAt}" in "${message.messageId}"';

					addMessageStmt.reset()
						.bindStringNamed(':messageId', messageId)
						.bindStringNamed(':senderEmail', sender.email)
						.bindStringNamed(':inReplyToJson', Json.stringify(message.inReplyTo))
						.bindStringNamed(':referencesJson', Json.stringify(message.references))
						.bindFloatNamed(':sentAt', sentAt.toTime())
						.bindStringNamed(':receivedAt', message.receivedAt)
						.bindStringNamed(':headersJson', Json.stringify(message.headers))
						.bindStringNamed(':blobId', message.blobId)
						.bindStringNamed(':jmapId', message.id)
						.executeStatement();
					addMessageDataStmt.reset()
						.bindStringNamed(':jmapId', message.id)
						.bindStringNamed(':subject', message.subject)
						.bindStringNamed(":textBody", textBody)
						.executeStatement();

					addAddresses(message.id, "from", message.from);
					addAddresses(message.id, "to", message.to);
					addAddresses(message.id, "cc", message.cc);
					addAddresses(message.id, "bcc", message.bcc);

					removeLabelMapStmt.reset().bindStringNamed(":jmapId", message.id).executeStatement();
					for (mailboxId => _ in (message.mailboxIds : DynamicAccess<Dynamic>))
						addLabelMapStmt.reset()
							.bindStringNamed(":jmapId", message.id)
							.bindStringNamed(":labelId", mailboxId)
							.executeStatement();
				}
			});
		}
	}

	private function syncBlobs() {
		var progressBar = new ProgressBar("Downloading message blobs");

		var allBlobs = db.sqlStatement('
			SELECT jmapId, blobId FROM messages
				WHERE blobZ IS NULL
				ORDER BY sentAt DESC
			')
			.executeQuery()
			.map((i) -> {
				var blobId = i.get("blobId").toString();
				var jmapId = i.get("jmapId").toString();
				return {
					jmapId: jmapId,
					blobId: blobId,
				};
			});

		var total = allBlobs.length;
		var count = 0;
		var curl = new Curl().setMaxTotalConnections(10);
		function addTransfer() {
			if (allBlobs.length == 0)
				return;
			var req = allBlobs.pop();
			curl.addTransfer(api.blobGet(req.blobId).onResult((data, responseCode) -> {
				if (responseCode != 200)
					throw 'Bad response for blob fetch: ${data.toString()}';

				count++;
				progressBar.redraw(count, total);
				var blobZ = Compress.run(data, 9);

				withoutTransaction(() -> {
					db.sqlStatement('UPDATE messages SET blobZ = :blobZ WHERE jmapId = :jmapId')
						.bindStringNamed(":jmapId", req.jmapId)
						.bindBlobNamed(":blobZ", blobZ)
						.executeStatement();
				});

				addTransfer();
			}));
		}
		for (i in 0...10)
			addTransfer();
		curl.execute();
		progressBar.close();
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
				CREATE TABLE IF NOT EXISTS addresses (
					addressId INTEGER NOT NULL PRIMARY KEY,
					email TEXT UNIQUE,
					name NULLABLE TEXT
				)
			');
			db.executeSql('CREATE INDEX IF NOT EXISTS addressesByEmail ON addresses(email)');

			db.executeSql('
				CREATE TABLE IF NOT EXISTS messages (
				 	rowid INTEGER PRIMARY KEY,
					jmapId TEXT UNIQUE NOT NULL,
					messageId TEXT,
					senderId REFERENCES addresses(addressId),
					inReplyToJson TEXT,
					referencesJson TEXT,
					sentAt INTEGER,
					headersJson TEXT,
					blobId TEXT,
					blobZ BLOB,
					downloaded INTEGER DEFAULT 0
				)
            ');
			db.executeSql('CREATE INDEX IF NOT EXISTS messagesByDownloaded ON messages(downloaded)');
			db.executeSql('CREATE INDEX IF NOT EXISTS messagesByJmapId ON messages(jmapId)');
			db.executeSql('CREATE INDEX IF NOT EXISTS messagesByMessageId ON messages(messageId)');
			db.executeSql('CREATE INDEX IF NOT EXISTS messagesBySentAt ON messages(sentAt)');
			db.executeSql('CREATE INDEX IF NOT EXISTS messagesByReceivedAt ON messages(receivedAt)');

			db.executeSql('
				CREATE TABLE IF NOT EXISTS selected (
					jmapId REFERENCES messages(jmapId) ON DELETE CASCADE DEFERRABLE
				)
			');

			db.executeSql('
				CREATE TABLE IF NOT EXISTS labels (
					labelId TEXT PRIMARY KEY,
					parentLabelId TEXT,
					name TEXT UNIQUE
				)
            ');
			db.executeSql('CREATE INDEX IF NOT EXISTS labelsByName ON labels(name)');

			db.executeSql('
				CREATE TABLE IF NOT EXISTS labelMap (
					jmapId REFERENCES messages(jmapId) ON DELETE CASCADE DEFERRABLE,
					labelId TEXT
				)
            ');
			db.executeSql('CREATE INDEX IF NOT EXISTS labelMapByMessage ON labelMap(jmapId)');
			db.executeSql('CREATE INDEX IF NOT EXISTS labelMapByLabel ON labelMap(labelId)');

			db.executeSql('
				CREATE VIRTUAL TABLE IF NOT EXISTS messageText
				 USING FTS4(subject, textBody)
			');
			db.executeSql('
				CREATE TRIGGER IF NOT EXISTS messageText_bd BEFORE DELETE ON messages BEGIN
					DELETE FROM messageText WHERE docid=old.rowid;
				END
			');

			for (kind in ["from", "to", "cc", "bcc"]) {
				db.executeSql('
					CREATE TABLE IF NOT EXISTS ${kind}Map (
						jmapId REFERENCES messages(jmapId) ON DELETE CASCADE DEFERRABLE,
						addressId REFERENCES addresses(addressId) ON DELETE CASCADE DEFERRABLE
					)
				');
				db.executeSql('CREATE INDEX IF NOT EXISTS ${kind}MapByJmapId ON ${kind}Map(jmapId)');
			}
		});
	}

	public function query(sql:String):SqliteStatement
		return db.sqlStatement(sql);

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

	public function getVariables():Map<String, String> {
		var map = new Map<String, String>();
		db.sqlStatement('SELECT name, value FROM variables').executeQuery().map(i -> {
			var name = i.get("name").toString();
			var value = i.get("value").toString();
			map[name] = value;
		});
		return map;
	}

	public function withoutTransaction<T>(callback:() -> T):T {
		while (true) {
			try {
				return callback();
			} catch (e:SqliteException) {
				if (e.code != Sqlite3.SQLITE_BUSY)
					throw e;
			}
			trace("database busy, retrying");
			Sys.sleep(0.1);
		}
	}

	public function withTransaction<T>(callback:() -> T):T {
		while (true) {
			db.executeSql("BEGIN");
			try {
				var result = callback();
				db.executeSql("COMMIT");
				return result;
			} catch (e:SqliteException) {
				db.executeSql("ROLLBACK");
				if (e.code != Sqlite3.SQLITE_BUSY) {
					trace(e);
					trace(e.details());
					throw e;
				}
			} catch (e:Exception) {
				trace("caught exception from within SQL callback!");
				db.executeSql("ROLLBACK");
				trace(e);
				trace(e.details());
				throw e;
			}
			trace("database busy, retrying transaction");
			Sys.sleep(0.1);
		}
	}
}
