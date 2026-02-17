package core;

import cpp.Char;
import cpp.ConstPointer;
import cpp.RawPointer;
import cpp.UInt8;
import cpp.Finalizable;
import cpp.Pointer;
import cpp.Reference;
import haxe.ds.Vector;
import haxe.io.Bytes;
import haxe.Exception;
import haxe.format.JsonParser;

@:include("sqlite3.h")
@:native("sqlite3")
extern class RawSqlite {}

@:include("sqlite3.h")
@:native("sqlite3_stmt")
extern class RawSqliteStmt {}

@:include("sqlite3.h")
@:native("sqlite3_value")
extern class RawSqliteValue {}

@:include("sqlite3.h")
extern class Sqlite3 {
	public static inline var SQLITE_OK = 0;
	public static inline var SQLITE_ERROR = 1;
	public static inline var SQLITE_INTERNAL = 2;
	public static inline var SQLITE_PERM = 3;
	public static inline var SQLITE_ABORT = 4;
	public static inline var SQLITE_BUSY = 5;
	public static inline var SQLITE_LOCKED = 6;
	public static inline var SQLITE_NOMEM = 7;
	public static inline var SQLITE_READONLY = 8;
	public static inline var SQLITE_INTERRUPT = 9;
	public static inline var SQLITE_IOERR = 10;
	public static inline var SQLITE_CORRUPT = 11;
	public static inline var SQLITE_NOTFOUND = 12;
	public static inline var SQLITE_FULL = 13;
	public static inline var SQLITE_CANTOPEN = 14;
	public static inline var SQLITE_PROTOCOL = 15;
	public static inline var SQLITE_EMPTY = 16;
	public static inline var SQLITE_SCHEMA = 17;
	public static inline var SQLITE_TOOBIG = 18;
	public static inline var SQLITE_CONSTRAINT = 19;
	public static inline var SQLITE_MISMATCH = 20;
	public static inline var SQLITE_MISUSE = 21;
	public static inline var SQLITE_NOLFS = 22;
	public static inline var SQLITE_AUTH = 23;
	public static inline var SQLITE_FORMAT = 24;
	public static inline var SQLITE_RANGE = 25;
	public static inline var SQLITE_NOTADB = 26;
	public static inline var SQLITE_NOTICE = 27;
	public static inline var SQLITE_WARNING = 28;
	public static inline var SQLITE_ROW = 100;
	public static inline var SQLITE_DONE = 101;

	@:native("sqlite3_errstr")
	extern static function errstr(code:Int):String;
}

class SqliteException extends Exception {
	public var code:Int;

	public function new(message:String, ?code:Int = Sqlite3.SQLITE_ERROR) {
		this.code = code;
		super('Sqlite exception: $message: ${Sqlite3.errstr(code)}');
	}
}

@:include("sqlite3.h")
class SqliteValue extends Finalizable {
	private var value:Pointer<RawSqliteValue>;

	public function new(value:Pointer<RawSqliteValue>) {
		this.value = untyped __cpp__("sqlite3_value_dup({0})", value);
		super();
	}

	public override function finalize() {
		untyped __cpp__("sqlite3_value_free({0})", value);
		super.finalize();
	}

	public inline function getType():Int{
		return untyped __cpp__("sqlite3_value_type({0})", value);
	}

	public inline function isNull():Bool {
		return untyped __cpp__("sqlite3_value_type({0}) == SQLITE_NULL", value);
	}

	public inline function toInt():Int {
		return untyped __cpp__("sqlite3_value_int({0})", value);
	}

	public inline function toFloat():Float {
		return untyped __cpp__("sqlite3_value_double({0})", value);
	}

	public inline function toString():String {
		return untyped __cpp__("(const char*)sqlite3_value_text({0})", value);
	}

	public inline function toBlob():Null<Bytes> {
		var count:Int = untyped __cpp__("sqlite3_value_bytes({0})", value);
		var ptr:RawPointer<UInt8> = untyped __cpp__("(unsigned char*)sqlite3_value_blob({0})", value);
		if (ptr == null)
			return null;

		var data:Array<UInt8> = [];
		data.resize(count);
		untyped __cpp__("memcpy({0}, {1}, {2})", data.getBase(), ptr, count);
		return Bytes.ofData(data);
	}

	public inline function toJson():Dynamic {
		return JsonParser.parse(toString());
	}
}

@:include("sqlite3.h")
class SqliteStatement extends Finalizable {
	private var db:Pointer<RawSqlite>;
	private var stmt:Pointer<RawSqliteStmt>;

	public function new(db:Pointer<RawSqlite>, stmt:Pointer<RawSqliteStmt>) {
		super();
		this.db = db;
		this.stmt = stmt;
	}

	public override function finalize() {
		untyped __cpp__("sqlite3_finalize({0})", stmt);
		super.finalize();
	}

	public function reset():SqliteStatement {
		untyped __cpp__("sqlite3_reset({0})", stmt);
		return this;
	}

	public function bindBool(index:Int, value:Bool):SqliteStatement {
		untyped __cpp__("sqlite3_bind_int({0}, {1}, {2})", stmt, index, value);
		return this;
	}

	public function bindBoolNamed(param:String, value:Bool):SqliteStatement {
		return bindBool(getParameterName(param), value);
	}

	public function bindInt(index:Int, value:Int):SqliteStatement {
		untyped __cpp__("sqlite3_bind_int({0}, {1}, {2})", stmt, index, value);
		return this;
	}

	public function bindIntNamed(param:String, value:Int):SqliteStatement {
		return bindInt(getParameterName(param), value);
	}

	public function bindFloat(index:Int, value:Float):SqliteStatement {
		untyped __cpp__("sqlite3_bind_double({0}, {1}, {2})", stmt, index, value);
		return this;
	}

	public function bindFloatNamed(param:String, value:Float):SqliteStatement {
		return bindFloat(getParameterName(param), value);
	}

	public function bindString(index:Int, value:Null<String>):SqliteStatement {
		if (value == null)
			untyped __cpp__("sqlite3_bind_null({0}, {1})", stmt, index);
		else
			untyped __cpp__("sqlite3_bind_text({0}, {1}, {2}, -1, SQLITE_TRANSIENT)", stmt, index, value);
		return this;
	}

	public function bindStringNamed(param:String, value:Null<String>):SqliteStatement {
		return bindString(getParameterName(param), value);
	}

	public function bindBlob(index:Int, value:Null<Bytes>):SqliteStatement {
		if (value == null)
			untyped __cpp__("sqlite3_bind_null({0}, {1})", stmt, index);
		else {
			var p = Pointer.ofArray(value.getData());
			untyped __cpp__("sqlite3_bind_blob({0}, {1}, {2}, {3}, SQLITE_TRANSIENT)", stmt, index, p, value.length);
		}
		return this;
	}

	public function bindBlobNamed(param:String, value:Null<Bytes>):SqliteStatement {
		return bindBlob(getParameterName(param), value);
	}

	private function getParameterName(param:String):Int {
		var index:Int = untyped __cpp__("sqlite3_bind_parameter_index({0}, {1})", stmt, param);
		if (index == 0)
			throw new SqliteException('Unknown SQLite parameter name \'$param\'');
		return index;
	}

	public function executeStatement():Void {
		var e:Int = untyped __cpp__("sqlite3_step({0})", stmt);
		if (e != Sqlite.DONE) {
			throw new SqliteException('Statement execution error', Sqlite.sqliteError(db));
		}
	}

	public function executeQuery():Iterator<Map<String, SqliteValue>> {
		var columnCount = untyped __cpp__("sqlite3_column_count({0})", stmt);
		var columnNames = new Vector<String>(columnCount);

		for (i in 0...columnCount) {
			columnNames[i] = untyped __cpp__("sqlite3_column_name({0}, {1})", stmt, i);
		}

		var status = untyped __cpp__("sqlite3_step({0})", stmt);
		return {
			hasNext: () -> status == Sqlite.ROW,
			next: () -> {
				switch (status) {
					case Sqlite.DONE:
						return null;

					case Sqlite.ROW:
						var data = new Map<String, SqliteValue>();
						for (i in 0...columnCount) {
							data[columnNames[i]] = new SqliteValue(untyped __cpp__("sqlite3_column_value({0}, {1})", stmt, i));
						}
						status = untyped __cpp__("sqlite3_step({0})", stmt);
						return data;

					default:
						throw new SqliteException('Cursor error', Sqlite.sqliteError(db));
				}
			}
		};
	}

	public function executeSimpleQuery():Map<String, SqliteValue> {
		return executeQuery().next();
	}
}

@:include("sqlite3.h")
class SqliteDatabase extends Finalizable {
	private var db:Pointer<RawSqlite>;
	private var cache = new Map<String, SqliteStatement>();

	public function new(db:Pointer<RawSqlite>) {
		super();
		this.db = db;
	}

	public function close():Void {
		untyped __cpp__("sqlite3_close({0})", db);
		db = null;
	}

	public override function finalize() {
		close();
		super.finalize();
	}

	public function sqlStatement(sql:String):SqliteStatement {
		var stmt = cache[sql];
		if (stmt == null) {
			untyped __cpp__("const char* rawtail;");
			untyped __cpp__("sqlite3_stmt* rawstmt;");
			var i:Int = untyped __cpp__("sqlite3_prepare_v2({0}, {1}, -1, &rawstmt, &rawtail)", db, sql);
			if (i != 0)
				throw new SqliteException('Error preparing statement', Sqlite.sqliteError(db));

			var tail:String = untyped __cpp__("rawtail");
			if (tail != "") {
				throw new SqliteException('Some of statement ignored: "${tail}"');
			}

			stmt = new SqliteStatement(db, untyped __cpp__("rawstmt"));
			cache[sql] = stmt;
		} else {
			stmt.reset();
		}
		return stmt;
	}

	public function executeSql(sql:String):Void {
		sqlStatement(sql).executeStatement();
	}

	public function getLastInsertRowId():Int {
		return untyped __cpp__("sqlite3_last_insert_rowid({0})", db);
	}
}

@:include("sqlite3.h")
@:buildXml('<target id="haxe"><lib name="-lsqlite3"/></target>')
class Sqlite {
	public static final DONE = untyped __cpp__("SQLITE_DONE");
	public static final ROW = untyped __cpp__("SQLITE_ROW");

	public static function open(path:String):SqliteDatabase {
		untyped __cpp__("sqlite3* rawdb");
		var i:Int = untyped __cpp__("sqlite3_open({0}, &rawdb)", path);
		var db:Pointer<RawSqlite> = untyped __cpp__("rawdb");
		if (i != 0)
			throw new SqliteException('Cannot open database', sqliteError(db));

		return new SqliteDatabase(db);
	}

	public static function sqliteError(db:Pointer<RawSqlite>):Int
		return untyped __cpp__("sqlite3_errcode({0})", db);
}
