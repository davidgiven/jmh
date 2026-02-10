#include "globals.h"
#include "mailstore.h"
#include "jmap.h"
#include "sqlite.h"
#include <zlib.h>

@implementation Mailstore
{
    SqliteDatabase* db;
    Jmap* jmap;
}

+ createWithFile:(OFString*)filename
      sessionUrl:(OFString*)sessionUrl
          apiKey:(OFString*)apiKey
{
    Mailstore* new = [ [Mailstore alloc] init ];
    new->db = [ SqliteDatabase ofFile : filename ];
    [new initialiseDatabase];
    new->jmap = [ Jmap toUrl : sessionUrl withApiKey : apiKey ];
    return new;
}

- (void)sync
{
    __block OFString* syncToken = [self getVariable:@"syncToken"];
    if (syncToken == nil)
        [self initialSync];
    else
    {
        OFLog(@"incremental sync");

        @try
        {
            for (;;)
            {
                id changesRes = [jmap methodCall:@"Email/changes"
                                      withParams:@{@"sinceState" : syncToken}];

                [self withTransaction:^{
                        [self addEmails:changesRes[@"created"]];
                        [self deleteEmails:changesRes[@"destroyed"]];
                        [self resyncEmails:changesRes[@"updated"]];

                        syncToken = changesRes[@"newState"];
                        [self setVariable:@"syncToken" toValue:syncToken];
                }];

                if (![changesRes[@"hasMoreChanges"] boolValue])
                    break;
            }
        }
        @catch (JmapException* e)
        {
            if ([[e code] isEqual:@"cannotCalculateChanges"])
                [self initialSync];
        }
    }

    [self syncSkeletons];
    [self syncBlobs];
}

- (void)initialSync
{
    OFLog(@"initial sync");

    id getRes = [jmap methodCall:@"Email/get" withParams:@{@"ids" : @[]}];
    OFString* startState = getRes[@"state"];

    id queryRes =
        [jmap methodCall:@"Email/query"
              withParams:@{@"position" : @0, @"collapseThreads" : @false}];
    if (queryRes[@"limit"] != nil)
    {
        OFLog(
            @"partial response received in initial sync --- this isn't "
            @"supported yet");
        abort();
    }

    [self withTransaction:^{
            [db executeSql:@"DELETE FROM messages"];
            [self addEmails:queryRes[@"ids"]];

            [self setVariable:@"syncToken" toValue:startState];
    }];
}

- (void)syncSkeletons
{
    OFLog(@"downloading message skeletons");

    SqliteStatement* addMessageStmt = [db sqlStatement:@R"(
					UPDATE messages SET 
						messageId = :messageId,
						senderJson = :senderJson,
						inReplyToJson = :inReplyToJson,
						referencesJson = :referencesJson,
						sentAt = :sentAt,
						headersJson = :headersJson,
						blobId = :blobId,
						downloaded = 1
					WHERE
						jmapId = :jmapId
            )"];
    SqliteStatement* addMessageDataStmt = [db sqlStatement:@R"(
					INSERT OR REPLACE INTO messageText (rowid, subject, textBody)
					VALUES (
						(SELECT rowId FROM messages WHERE jmapId = :jmapId),
						:subject, :textBody)
            )"];
    SqliteStatement* addLabelMapStmt = [db sqlStatement:@R"(
				 	INSERT INTO labelMap (jmapId, labelId) VALUES (:jmapId, :labelId)
            )"];
    SqliteStatement* addressInsertStmt = [db sqlStatement:@R"(
                    INSERT INTO addresses (email, name) VALUES (:email, :name)
                    ON CONFLICT(email) DO
                        UPDATE SET email = :email, name = :name
            )"];

    for (;;)
    {
        __block bool finished = false;

        [self withTransaction:^{
                int totalCount = [[db
                    executeSimpleQuery:@"SELECT COUNT(*) FROM messages"] asInt];
                int remainingCount = [[db executeSimpleQuery:
                        @"SELECT COUNT(*) FROM messages WHERE downloaded = 0"]
                    asInt];

                SqliteStatement* getPendingStmt = [db sqlStatement:
                        @"SELECT jmapId FROM messages WHERE downloaded = 0 "
                        @"LIMIT "
                        @":limit"];
                [getPendingStmt bindInt:@":limit"
                                toValue:1000]; //[jmap maxObjectsInGet]];
                OFMutableArray<OFString*>* pendingIds = [OFMutableArray array];
                for (id i in [getPendingStmt executeQuery])
                    [pendingIds addObject:[i[@"jmapId"] asString]];

                OFLog(@"fetching %d/%d", remainingCount, totalCount);
                if ([pendingIds count] == 0)
                {
                    finished = true;
                    return;
                }

                id getRes = [jmap methodCall:@"Email/get"
                                  withParams:@{
                                      @"ids" : pendingIds,
                                      @"properties" : @[
                                          @"messageId",
                                          @"mailboxIds",
                                          @"inReplyTo",
                                          @"references",
                                          @"sender",
                                          @"from",
                                          @"to",
                                          @"cc",
                                          @"bcc",
                                          @"subject",
                                          @"sentAt",
                                          @"headers",
                                          @"blobId",
                                          @"textBody",
                                          @"bodyValues",
                                      ],
                                      @"fetchTextBodyValues" : @true,
                                  }];

                void (^addAddresses)(OFString* jmapId,
                    OFString* table,
                    OFArray<id>* addresses) = ^(OFString* jmapId,
                    OFString* table,
                    OFArray<id>* addresses) {
                        SqliteStatement* mapInsertStmt = [db
                            sqlStatement:[OFString stringWithFormat:
                                                 @"INSERT OR IGNORE INTO %@Map "
                                                 @"(jmapId, addressId) "
                                                 @"VALUES (:jmapId,"
                                                 @"  (SELECT addressId FROM "
                                                 @"addresses WHERE email = "
                                                 @":email))",
                                             table]];

                        if ([addresses isNotNil])
                        {
                            for (id address in addresses)
                            {
                                OFString* email = address[@"email"];

                                [addressInsertStmt reset];
                                [addressInsertStmt bindString:@":name"
                                                      toValue:address[@"name"]];
                                [addressInsertStmt bindString:@":email"
                                                      toValue:email];
                                [addressInsertStmt executeStatement];

                                [mapInsertStmt reset];
                                [mapInsertStmt bindString:@":jmapId"
                                                  toValue:jmapId];
                                [mapInsertStmt bindString:@":email"
                                                  toValue:email];
                                [mapInsertStmt executeStatement];
                            }
                        }
                };

                for (id message in getRes[@"list"])
                {
                    @autoreleasepool
                    {
                        OFString* jmapId = message[@"id"];

                        id bodyValues = message[@"bodyValues"];
                        OFMutableArray<OFString*>* bodyParts =
                            [OFMutableArray array];
                        for (id part in message[@"textBody"])
                        {
                            OFString* value =
                                bodyValues[part[@"partId"]][@"value"];
                            if ([value isNotNil])
                                [bodyParts addObject:value];
                        }
                        OFString* textBody =
                            [bodyParts componentsJoinedByString:@"\n"];

                        OFString* messageId = nil;
                        id messageIdContainer = message[@"messageId"];
                        if ([messageIdContainer isNotNil])
                            messageId = messageIdContainer[0];
                        if (![messageId isNotNil])
                            messageId = jmapId;

                        [addMessageStmt reset];
                        [addMessageStmt bindString:@":messageId"
                                           toValue:messageId];
                        [addMessageStmt
                            bindString:@":senderJson"
                               toValue:[message[@"sender"] JSONRepresentation]];
                        [addMessageStmt bindString:@":inReplyToJson"
                                           toValue:[message[@"inReplyTo"]
                                                       JSONRepresentation]];
                        [addMessageStmt bindString:@":referencesJson"
                                           toValue:[message[@"references"]
                                                       JSONRepresentation]];
                        [addMessageStmt bindString:@":headersJson"
                                           toValue:[message[@"headers"]
                                                       JSONRepresentation]];
                        [addMessageStmt bindString:@":sentAt"
                                           toValue:message[@"sentAt"]];
                        [addMessageStmt bindString:@":blobId"
                                           toValue:message[@"blobId"]];
                        [addMessageStmt bindString:@":jmapId" toValue:jmapId];
                        [addMessageStmt executeStatement];

                        [addMessageDataStmt reset];
                        [addMessageDataStmt bindString:@":jmapId"
                                               toValue:jmapId];
                        [addMessageDataStmt bindString:@":subject"
                                               toValue:message[@"subject"]];
                        [addMessageDataStmt bindString:@":textBody"
                                               toValue:textBody];
                        [addMessageDataStmt executeStatement];

                        addAddresses(jmapId, @"from", message[@"from"]);
                        addAddresses(jmapId, @"to", message[@"to"]);
                        addAddresses(jmapId, @"cc", message[@"cc"]);
                        addAddresses(jmapId, @"bcc", message[@"bcc"]);

                        for (OFString* labelId in
                            [message[@"mailboxIds"] keyEnumerator])
                        {
                            [addLabelMapStmt reset];
                            [addLabelMapStmt bindString:@":jmapId"
                                                toValue:jmapId];
                            [addLabelMapStmt bindString:@":labelId"
                                                toValue:labelId];
                            [addLabelMapStmt executeStatement];
                        }
                    }
                }
        }];

        if (finished)
            break;
    }
}

- (void)syncBlobs
{
    OFLog(@"downloading message blobs");
    OFArray<id>* allBlobs = [[[db sqlStatement:@R"(
		SELECT jmapId, blobId FROM messages
		    WHERE blobZ IS NULL
		    ORDER BY sentAt DESC
        )"] executeQuery] allObjects];

    int count = 0;
    size_t bytes = 0;
    OFDate* startTime = [OFDate date];
    for (id r in allBlobs)
    {
        OFString* jmapId = [r[@"jmapId"] asString];
        OFString* blobId = [r[@"blobId"] asString];

        OFTimeInterval elapsed =
            [[OFDate date] timeIntervalSinceDate:startTime];
        OFLog(@"%d/%d; %0.3f kB; %0.3f kBps",
            count,
            [allBlobs count],
            bytes / 1024.0,
            bytes / elapsed / 1024.0);
        OFData* blob = [[jmap getBlob:blobId] readDataUntilEndOfStream];
        size_t size = compressBound([blob count]);
        bytes += size;
        void* compressedBuffer = OFAllocMemory(compressBound([blob count]), 1);
        int res = compress(compressedBuffer, &size, [blob items], [blob count]);
        if (res != Z_OK)
        {
            OFLog(@"compression failed!");
            abort();
        }

        OFData* blobZ = [OFData dataWithItemsNoCopy:compressedBuffer
                                              count:size
                                       freeWhenDone:true];

        SqliteStatement* stmt = [db sqlStatement:
                @"UPDATE messages SET blobZ = :blobZ WHERE jmapId = :jmapId"];
        [stmt bindString:@":jmapId" toValue:jmapId];
        [stmt bindBlob:@":blobZ" toValue:blobZ];
        [stmt executeStatement];

        count++;
    }
}

- (void)addEmails:(OFArray<OFString*>*)ids
{
    OFLog(@"adding %d messages", [ids count]);
    SqliteStatement* stmt = [db sqlStatement:
            @"INSERT INTO messages (jmapId, downloaded) VALUES (:jmapId, "
            @"0)"];
    for (OFString* jmapId in ids)
    {
        [stmt reset];
        [stmt bindString:@":jmapId" toValue:jmapId];
        [stmt executeStatement];
    }
}

- (void)deleteEmails:(OFArray<OFString*>*)ids
{
    OFLog(@"deleting %d messages", [ids count]);
    SqliteStatement* stmt =
        [db sqlStatement:@"DELETE FROM messages WHERE jmapId = :jmapId"];
    for (OFString* jmapId in ids)
    {
        [stmt reset];
        [stmt bindString:@":jmapId" toValue:jmapId];
        [stmt executeStatement];
    }
}

- (void)resyncEmails:(OFArray<OFString*>*)ids
{
    OFLog(@"resyncing %d messages", [ids count]);
    SqliteStatement* stmt = [db sqlStatement:
            @"UPDATE messages SET downloaded = 0 WHERE jmapId = "
            @":jmapId"];
    for (OFString* jmapId in ids)
    {
        [stmt reset];
        [stmt bindString:@":jmapId" toValue:jmapId];
        [stmt executeStatement];
    }
}

- (void)initialiseDatabase
{
    [db executeSql:@"PRAGMA encoding = \"UTF-8\""];
    [db executeSql:@"PRAGMA synchronous = OFF"];
    [db executeSql:@"PRAGMA foreign_keys = ON"];
    [db executeSql:@"PRAGMA temp_store = MEMORY"];

    [self withTransaction:^{
            [db executeSql:@R"(
				CREATE TABLE IF NOT EXISTS variables (
					name TEXT PRIMARY KEY,
					value TEXT
				)
      )"];
            [db executeSql:@R"(
				CREATE TABLE IF NOT EXISTS messages (
				 	rowid INTEGER PRIMARY KEY,
					jmapId TEXT UNIQUE NOT NULL,
					messageId TEXT,
					senderJson TEXT,
					inReplyToJson TEXT,
					referencesJson TEXT,
					sentAt TEXT,
					headersJson TEXT,
					blobId TEXT,
					blobZ BLOB,
					downloaded INTEGER DEFAULT 0
				)
      )"];
            [db executeSql:
                    @R"(CREATE INDEX IF NOT EXISTS messagesByJmapId ON messages(jmapId))"];
            [db executeSql:
                    @R"(CREATE INDEX IF NOT EXISTS messagesByMessageId ON messages(messageId))"];

            [db executeSql:@R"(
                    CREATE TABLE IF NOT EXISTS labels (
                        labelId TEXT PRIMARY KEY,
                        name TEXT UNIQUE
                    )
      )"];
            [db executeSql:
                    @R"(CREATE INDEX IF NOT EXISTS labelsByName ON labels(name))"];

            [db executeSql:@R"(
                    CREATE TABLE IF NOT EXISTS labelMap (
                        jmapId REFERENCES messages(jmapId) ON DELETE CASCADE DEFERRABLE,
                        labelId TEXT
                    )
      )"];
            [db executeSql:
                    @R"(CREATE INDEX IF NOT EXISTS labelMapByMessage ON labelMap(jmapId))"];
            [db executeSql:
                    @R"(CREATE INDEX IF NOT EXISTS labelMapByLabel ON labelMap(labelId))"];

            [db executeSql:@R"(
                    CREATE VIRTUAL TABLE IF NOT EXISTS messageText
                        USING FTS4(subject, textBody)
      )"];
            [db executeSql:@R"(
                    CREATE TRIGGER IF NOT EXISTS messageText_bd BEFORE DELETE ON messages BEGIN
                        DELETE FROM messageText WHERE docid=old.rowid;
                    END
      )"];

            [db executeSql:@R"(
                    CREATE TABLE IF NOT EXISTS addresses (
                        addressId INTEGER NOT NULL PRIMARY KEY,
                        email TEXT UNIQUE,
                        name NULLABLE TEXT
                    )
      )"];
            [db executeSql:
                    @R"(CREATE INDEX IF NOT EXISTS addressesByEmail ON addresses(email))"];

            for (OFString* s in @[ @"from", @"to", @"cc", @"bcc" ])
            {
                [db executeSql:[OFString stringWithFormat:@R"(
                        CREATE TABLE IF NOT EXISTS %@Map (
                            jmapId REFERENCES messages(jmapId) ON DELETE CASCADE DEFERRABLE,
                            addressId REFERENCES addresses(addressId) ON DELETE CASCADE DEFERRABLE
                        )
            )", s]];
                [db executeSql:
                        [OFString stringWithFormat:
                                @R"(CREATE INDEX IF NOT EXISTS %@MapByJmapId ON %@Map(jmapId))",
                            s,
                            s]];
            }
    }];
}

- (OFString*)getVariable:(OFString*)key
{
    SqliteStatement* stmt =
        [db sqlStatement:@"SELECT value FROM variables WHERE name = :name"];
    [stmt bindString:@":name" toValue:key];
    return [[[[stmt executeQuery] nextObject] objectForKey:@"value"] asString];
}

- (void)setVariable:(OFString*)key toValue:(OFString*)value
{
    SqliteStatement* stmt = [db sqlStatement:
            @"INSERT OR REPLACE INTO variables (name, value) VALUES "
            @"(:name, "
            @":value)"];
    [stmt bindString:@":name" toValue:key];
    [stmt bindString:@":value" toValue:value];
    [stmt executeStatement];
}

- (void)withTransaction:(void (^)(void))cb
{
#if 1
    [db executeSql:@"BEGIN"];
    @try
    {
        cb();
        [db executeSql:@"COMMIT"];
    }
    @catch (OFException* e)
    {
        [db executeSql:@"ROLLBACK"];
        @throw;
    }
#else
    cb();
#endif
}
@end
