import tink.cli.Rest;
import scopes.Protect;
import core.Mailstore;
import core.Sqlite.SqliteStatement;

typedef Query = {
	sql:String,
	applicator:(statement:SqliteStatement) -> Void
};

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

	public function queryMessages(...queries:Query) {
		var sql = 'SELECT * FROM messages';
		var first = true;
		for (query in queries) {
			if (first) {
				sql += ' WHERE ';
				first = false;
			} else
				sql += ' AND ';

			sql += '(${query.sql})';
		}

		var stmt = mailstore.query(sql);
		for (query in queries) {
			if (query.applicator != null)
				query.applicator(stmt);
		}
		return stmt;
	}
}
