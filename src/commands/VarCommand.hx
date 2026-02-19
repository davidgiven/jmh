package commands;

import tink.cli.Rest;

class VarCommand extends AbstractCommand {
	public function runImpl(...args:String) {
		switch (args.length) {
			case 0:
				for (name => value in mailstore.getVariables())
					stdout.writeString('$name = $value\n');

			case 1:
				var name = args[0];
				var value = mailstore.getVariable(name);
				stdout.writeString('$name = $value\n');

			case 2:
				var name = args[0];
				var value = args[1];
				mailstore.setVariable(name, value);
				stdout.writeString('Variable "$name" set.\n');

			default:
				throw "Bad syntax";
		}
	}
}
