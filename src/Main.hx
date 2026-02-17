import commands.InitCommand;
import commands.SyncCommand;
import commands.VarCommand;
import commands.ListCommand;
import commands.ExportCommand;
import core.Mailstore;
import tink.Cli;
import tink.cli.Rest;

class CommandHandler {
	public var database:String = "mail.db";

	public function new(){}

	@:command
	public function init() {
		new InitCommand(database).run();
	}

	@:command
	public function sync() {
		new SyncCommand(database).run();
	}

	@:command
	public function list() {
		new ListCommand(database).run();
	}

	@:command
	public function export(rest: Rest<String>) {
		new ExportCommand(database).run.bind(rest.asArray())();
	}

	@:command("var")
	public function varCmd(rest:Rest<String>){
		new VarCommand(database).run.bind(rest.asArray())();
	}

	@:defaultCommand
	public function help(){
		Sys.stdout().writeString("No help yet!\n");
		Sys.exit(1);
	}

}

class Main {
	static public function main() {
		Cli.process(Sys.args(), new CommandHandler()).handle(Cli.exit);
	}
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
