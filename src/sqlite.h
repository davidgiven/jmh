#pragma once

typedef struct sqlite3 sqlite3;
typedef struct sqlite3_stmt sqlite3_stmt;
typedef struct sqlite3_value sqlite3_value;

@class SqliteDatabase;
@class SqliteStatement;

@interface SqliteValue : OFObject
+ (SqliteValue*)withValue:(sqlite3_value*)value;
- (bool)isNull;
- (OFString*)asString;
- (int64_t)asInt;
@end

@interface SqliteCursor : OFEnumerator <OFEnumeration>
+ (SqliteCursor*)cursorForDatabase:(SqliteDatabase*)database
                         statement:(SqliteStatement*)statement;
- (OFEnumerator<OFDictionary<OFString*, SqliteValue*>*>*)objectEnumerator;
- (OFDictionary<OFString*, SqliteValue*>*)nextObject;
@end

@interface SqliteStatement : OFObject
+ (SqliteStatement*)statementForDatabase:(SqliteDatabase*)database
                               statement:(OFString*)string;
- (void)executeStatement;
- (SqliteCursor*)executeQuery;
- (void)reset;
- (sqlite3_stmt*)rawStmt;

- (void)bindString:(OFString*)name toValue:(OFString*)value;
- (void)bindInt:(OFString*)name toValue:(int64_t)value;
- (void)bindBlob:(OFString*)name toValue:(OFData*)value;
@end

@interface SqliteDatabase : OFObject
+ (instancetype)ofFile:(OFString*)filename;
- (void)throwError:(OFString*)description;
- (void)close;
- (sqlite3*)rawDb;
- (SqliteStatement*)sqlStatement:(OFString*)sql;
- (void)executeSql:(OFString*)sql;
- (SqliteValue*)executeSimpleQuery:(OFString*)sql;
- (int64_t)lastInsertRowId;
@end

@interface SqliteException : OFException
@end
