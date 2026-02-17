package commands;

import core.Mailstore;

class SyncCommand extends AbstractCommand {
	public function runImpl(...args:String) {
		mailstore.sync();
	}
}
