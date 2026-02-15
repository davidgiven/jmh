import tink.cli.Rest;
import scopes.Protect;
import core.Mailstore;

abstract class AbstractCommand {
    var stdout = Sys.stdout();

	var databaseFile:String;
	var mailstore:Mailstore;

	public function new(databaseFile:String) {
		this.databaseFile = databaseFile;
	}

	public abstract function runImpl(...args:String):Void;

	public function run(...args:String) {
		Protect.protect({
			mailstore = new Mailstore(databaseFile);
			runImpl.bind(args)();
		}, {
			mailstore.close();
		});
	}
}
