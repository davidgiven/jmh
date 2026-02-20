package commands;

import core.Mailstore;
import core.ProgressBar;
import haxe.DynamicAccess;
import haxe.io.Bytes;
import haxe.io.BytesBuffer;
import haxe.io.Encoding;
import haxe.io.StringInput;
import haxe.zip.Uncompress;
import sys.io.File;
import thx.DateTime;
import thx.DateTimeUtc;
import core.Message;

using StringTools;
using core.Utils;
using thx.Iterators;

class ExportCommand extends AbstractCommand {
	public function runImpl(...args:String) {
		var allMessages = mailstore.query('SELECT COUNT(*) AS count FROM messages')
			.executeSimpleQuery()
			.get("count")
			.toInt();
		var downloadedMessages = mailstore.query('
            SELECT COUNT(*) AS count FROM messages WHERE downloaded = 1 AND blobZ IS NOT NULL
        ')
			.executeSimpleQuery()
			.get("count")
			.toInt();
		if (allMessages != downloadedMessages)
			throw "Not all blobs have been downloaded yet";

		var progressBar = new ProgressBar("Writing to mboxcl2 file");
		var fileOutput = File.write("out.mbox");
		var bigMessages = mailstore.query('
                SELECT 
					jmapId,
                    (SELECT email
                    FROM addresses
                    WHERE addresses.addressId = messages.senderId
                    ) AS email,
                    sentAt,
                    messageId,
					headersJson,
                    blobZ
                FROM messages
                ORDER BY sentAt ASC
            ')
			.executeQuery();

		var getLabelsStmt = mailstore.query('
				SELECT
					(SELECT name
					 FROM labels
					 WHERE labels.labelId = labelMap.labelId
					) AS name
				FROM labelMap
				WHERE jmapId = :jmapId
				ORDER BY name ASC
			');

		function writeCr() {
			fileOutput.writeString("\n");
		}

		function writeLine(s:String) {
			fileOutput.writeString(s);
			writeCr();
		}

		var pattern = ~/^>*From /;
		var headerPattern = ~/^.*^$/m;
		var count = 0;
		for (i in bigMessages) {
			progressBar.redraw(count++, allMessages);

			var jmapId = i.get("jmapId").toString();
			var email = i.get("email").toString();
			var sentAt = DateTimeUtc.fromTime(i.get("sentAt").toFloat());
			var blobz = i.get("blobZ").toBlob();
			var headers = (i.get("headersJson").toJson() : Array<Dynamic>);
			var blob = Uncompress.run(blobz);
			var content = findContent(blob);

			var labels = getLabelsStmt.reset().bindStringNamed(":jmapId",jmapId).executeQuery().map(i -> i.get("name").toString());

			writeLine('From $email ${sentAt.toCTime()}');
			for (h in headers) {
				var lname = h.name.toLowerCase();
				/* We'll correct this later */
				if ((lname == "content-length") || (lname == "x-jmh-labels"))
					continue;
				/* Drop malformed 'From ' lines (note: not 'From: ') */
				if (lname.startsWith("from "))
					continue;

				fileOutput.writeString(h.name);
				fileOutput.writeString(":");
				fileOutput.writeString(h.value);
				writeCr();
			}
			fileOutput.writeString('X-JMH-Labels:');
			fileOutput.writeString(labels.join(','));
			fileOutput.writeString('\n');

			fileOutput.writeString('Content-Length:${content.length}\n\n');
			fileOutput.writeFullBytes(content, 0, content.length);
			writeCr();
		}
		fileOutput.close();
		progressBar.close();
	}

	private static function findContent(bytes:Bytes):Bytes {
		var data = bytes.getData();
		var pos = 0;
		while (true) {
			pos = data.indexOf(13, pos)+1;
			if (pos == 0)
				throw "malformed message";
			if ((data[pos + 0] == 10) && (data[pos + 1] == 13) && (data[pos + 2] == 10)) {
				pos += 3;
				break;
			}
		}

		var output = new BytesBuffer();
		while (pos != bytes.length) {
			var b = data[pos++];
			if (b != 13)
				output.addByte(b);
		}
		return output.getBytes();
	}
}
