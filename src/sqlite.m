#include "globals.h"
#include <sqlite3.h>
#include "sqlite.h"

@implementation SqliteException
{
    OFString* description;
}

- (instancetype)initWithDescription:(OFString*)descr
{
    self->description = descr;
    return self;
}

- (OFString*)description
{
    return self->description;
}
@end

@implementation SqliteValue
{
    sqlite3_value* _value;
}

+ (SqliteValue*)withValue:(sqlite3_value*)value
{
    SqliteValue* new = [ [SqliteValue alloc] init ];
    new->_value = value;
    return new;
}

- (void)dealloc
{
    sqlite3_value_free(_value);
}

- (bool)isNull
{
    return (sqlite3_value_type(_value) == SQLITE_NULL);
}

- (OFString*)asString
{
    if (sqlite3_value_type(_value) == SQLITE_NULL)
        return nil;
    return
        [OFString stringWithUTF8String:(const char*)sqlite3_value_text(_value)];
}

- (int64_t)asInt
{
    return sqlite3_value_int(_value);
}

- (OFString*)description
{
    return [OFString stringWithFormat:@"SqliteValue<%d, %s>",
        sqlite3_value_type(_value),
        sqlite3_value_text(_value)];
}
@end

@implementation SqliteCursor
{
    SqliteDatabase* _database;
    SqliteStatement* _statement;
    OFMutableArray<OFString*>* _columns;
    bool _finished;
}

+ (SqliteCursor*)cursorForDatabase:(SqliteDatabase*)database
                         statement:(SqliteStatement*)statement
{
    return [[SqliteCursor alloc] initForDatabase:database statement:statement];
}

- (SqliteCursor*)initForDatabase:(SqliteDatabase*)database
                       statement:(SqliteStatement*)statement
{
    _database = database;
    _statement = statement;
    _finished = false;

    int columnCount = sqlite3_column_count([_statement rawStmt]);
    _columns = [OFMutableArray array];

    for (int i = 0; i < columnCount; i++)
    {
        const char* name = sqlite3_column_name([_statement rawStmt], i);
        [_columns addObject:[OFString stringWithUTF8String:name]];
    }

    return self;
}

- (OFEnumerator*)objectEnumerator
{
    return self;
}

- (OFDictionary<OFString*, SqliteValue*>*)nextObject
{
    if (_finished)
        return nil;

    int status = sqlite3_step([_statement rawStmt]);
    switch (status)
    {
        case SQLITE_DONE:
            _finished = true;
            return nil;

        case SQLITE_ROW:
        {
            OFMutableDictionary<OFString*, SqliteValue*>* data =
                [OFMutableDictionary dictionary];
            for (int i = 0; i < [_columns count]; i++)
            {
                sqlite3_value* value = sqlite3_value_dup(
                    sqlite3_column_value([_statement rawStmt], i));
                data[_columns[i]] = [SqliteValue withValue:value];
            }
            return data;
        }

        default:
            [_database throwError:@"cursor error"];
            abort();
    }
}
@end

@implementation SqliteStatement
{
    SqliteDatabase* database;
    sqlite3_stmt* rawstmt;
}

+ (SqliteStatement*)statementForDatabase:(SqliteDatabase*)database
                               statement:(OFString*)statement
{
    SqliteStatement* new = [ [SqliteStatement alloc] init ];
    new->database = database;

    const char* rawtail;
    int i = sqlite3_prepare_v2(
        [database rawDb], [statement UTF8String], -1, &new->rawstmt, &rawtail);
    if (i != 0)
        [database throwError:@"SQL compilation failed"];

    if (*rawtail != 0)
        [database
            throwError:[OFString
                           stringWithFormat:@"Some of statement ignored: %s",
                           rawtail]];
    return new;
}

- (void)dealloc
{
    sqlite3_finalize(rawstmt);
}

- (sqlite3_stmt*)rawStmt
{
    return rawstmt;
}

- (void)reset
{
    sqlite3_reset(rawstmt);
}

- (int)getParameterByName:(OFString*)name
{
    int index = sqlite3_bind_parameter_index(rawstmt, [name UTF8String]);
    if (index == 0)
        [database
            throwError:[OFString stringWithFormat:
                               @"unknown Sqlite parameter name '%@'", name]];
    return index;
}

- (void)bindString:(OFString*)name toValue:(OFString*)value
{
    // OFLog(@"bind %@ -> %@", name, value);
    int index = [self getParameterByName:name];
    if ([value isNotNil])
        sqlite3_bind_text(
            rawstmt, index, [value UTF8String], -1, SQLITE_TRANSIENT);
    else
        sqlite3_bind_null(rawstmt, index);
}

- (void)bindInt:(OFString*)name toValue:(int64_t)value
{
    // OFLog(@"bind %@ -> %lld", name, value);
    int index = [self getParameterByName:name];
    sqlite3_bind_int(rawstmt, index, value);
}

- (void)bindBlob:(OFString*)name toValue:(OFData*)value
{
    int index = [self getParameterByName:name];
    sqlite3_bind_blob(rawstmt, index, [value items], [value count], SQLITE_TRANSIENT);
}

- (void)executeStatement
{
    int e = sqlite3_step(rawstmt);
    if (e != SQLITE_DONE)
        [database throwError:@"Statement execution error"];
}

- executeQuery
{
    return [SqliteCursor cursorForDatabase:database statement:self];
}

@end

@implementation SqliteDatabase
{
    sqlite3* db;
}

+ (instancetype)ofFile:(OFString*)filename
{
    SqliteDatabase* new = [ [SqliteDatabase alloc] init ];

    OFLog(@"opening database '%@'", filename);
    int i = sqlite3_open([filename UTF8String], &new->db);
    if (i != SQLITE_OK)
        [new throwError:@"could not open database file"];
    return new;
}

- (void)dealloc
{
    [self close];
}

- (void)close
{
    OFLog(@"closing database");
}

- (sqlite3*)rawDb
{
    return db;
}

- (SqliteStatement*)sqlStatement:(OFString*)statement
{
    return [SqliteStatement statementForDatabase:self statement:statement];
}

- (void)throwError:(OFString*)description
{
    @throw [[SqliteException alloc]
        initWithDescription:[OFString stringWithFormat:@"Sqlite error: %@: %s",
                                description,
                                sqlite3_errmsg(db)]];
}

- (void)executeSql:(OFString*)sql
{
    [[self sqlStatement:sql] executeStatement];
}

- (SqliteValue*)executeSimpleQuery:(OFString*)sql
{
    SqliteCursor* cursor = [[self sqlStatement:sql] executeQuery];
    OFDictionary<OFString*, SqliteValue*>* row = [cursor nextObject];
    if (row == nil)
        return nil;

    return [[row objectEnumerator] nextObject];
}

- (int64_t)lastInsertRowId
{
    return sqlite3_last_insert_rowid(db);
}
@end