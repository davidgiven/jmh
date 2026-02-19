package commands;

import tink.cli.Rest;
import core.Mailstore;

class InitCommand extends AbstractCommand {
	public function runImpl(...args:String) {
		mailstore.initialiseDatabase();
        stdout.writeString('Database initialised.\n');
        stdout.writeString('Remember to set the serverUrl and apiKey variables with "jmh var"!\n');
	}
}

