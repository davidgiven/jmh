package commands;

import tink.cli.Rest;
import core.Mailstore;

class SyncCommand extends AbstractCommand {
	public function runImpl(...args:String) {
		mailstore.connect();
		mailstore.sync();
	}
}
