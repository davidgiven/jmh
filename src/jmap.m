#include "globals.h"
#include "sqlite.h"
#include "jmap.h"
#include "httpclientpusherdelegate.h"

@implementation JmapException
{
    OFString* _description;
    OFString* _code;
}

+ (JmapException*)withDescription:(OFString*)description andCode:(OFString*)code
{
    JmapException* new = [ JmapException exception ];
    new->_code = code;
    new->_description = description;
    return new;
}

- (OFString*)description
{
    return
        [OFString stringWithFormat:@"Jmap error: %@: %@", _code, _description];
}
@end

@implementation JmapHttpException
{
    int statusCode;
}

+ (void)throwWithStatusCode:(int)status
{
    @throw [[JmapHttpException alloc] initWithStatusCode:status];
}

- (instancetype)initWithStatusCode:(int)status
{
    statusCode = status;
    return self;
}

- (OFString*)description
{
    return [OFString stringWithFormat:@"HTTP error %d", statusCode];
}
@end

@implementation Jmap
{
    OFString* sessionKey;
    OFHTTPClient* http;
    OFDictionary* session;
    OFString* apiUrl;
    OFString* blobUrl;
    OFString* accountId;
    id account;
    id globalCoreCapabilities;
    id accountMailCapabilities;
}

+ (Jmap*)toUrl:(OFString*)url withApiKey:(OFString*)key
{
    Jmap* new = [ [Jmap alloc] init ];
    new->sessionKey = key;
    [new connect:url];
    return new;
}

- (void)connect:(OFString*)sessionUrl
{
    http = [OFHTTPClient client];
    session = [self jsonGet:nil from:sessionUrl];
    blobUrl = session[@"downloadUrl"];
    apiUrl = session[@"apiUrl"];
    id accounts = session[@"accounts"];
    accountId = [[accounts keyEnumerator] nextObject];
    OFLog(@"account ID: %@", accountId);
    account = accounts[accountId];

    id globalCapabilities = session[@"capabilities"];
    globalCoreCapabilities = globalCapabilities[@"urn:ietf:params:jmap:core"];
    // OFLog(@"global capabilities = %@", globalCoreCapabilities);

    id accountCapabilities = account[@"accountCapabilities"];
    accountMailCapabilities = accountCapabilities[@"urn:ietf:params:jmap:mail"];
    // OFLog(@"account capabilities = %@", accountMailCapabilities);

    _maxObjectsInGet = [globalCoreCapabilities[@"maxObjectsInGet"] intValue];
}

- (id)methodCall:(OFString*)name withParams:(id)params
{
    params = [OFMutableDictionary dictionaryWithDictionary:params];
    params[@"accountId"] = accountId;
    id json = @{
        @"using" :
            @[ @"urn:ietf:params:jmap:core", @"urn:ietf:params:jmap:mail" ],
        @"methodCalls" : @[ @[ name, params, @"" ] ]
    };

    id res = [self jsonGet:json from:apiUrl];
    [self checkResponseErrors:res];
    return res[@"methodResponses"][0][1];
}

- (void)checkResponseErrors:(id)res
{
    for (id m in res[@"methodResponses"])
    {
        if ([m[0] isEqual:@"error"])
            @throw [JmapException withDescription:m[1][@"description"]
                                          andCode:m[1][@"type"]];
    }
}

- (id)jsonGet:(id)json from:(OFString*)url
{
    OFHTTPRequest* req =
        [OFHTTPRequest requestWithIRI:[OFIRI IRIWithString:url]];
    if (json != nil)
    {
        [req setHeaders:@{
            @"Content-Type" : @"application/json; charset=utf-8",
            @"Authorization" :
                [OFString stringWithFormat:@"Bearer %@", sessionKey],
            @"Accept" : @"application/json",
            @"Transfer-Encoding" : @"chunked"
        }];
        id delegate =
            [HttpClientPusherDelegate withData:[json JSONRepresentation]];
        [http setDelegate:delegate];
        [req setMethod:OFHTTPRequestMethodPost];
    }
    else
    {
        [req setHeaders:@{
            @"Authorization" :
                [OFString stringWithFormat:@"Bearer %@", sessionKey],
            @"Accept" : @"application/json"
        }];
        [http setDelegate:nil];
    }

    // OFLog(@"HTTP request: %d bytes", [[json JSONRepresentation] length]);
    OFHTTPResponse* res = [http performRequest:req];
    OFString* resData = [res readString];
    // OFLog(@"HTTP response: %d bytes", [resData length]);
    if ([res statusCode] != 200)
        [JmapHttpException throwWithStatusCode:[res statusCode]];

    return [resData objectByParsingJSONWithDepthLimit:32];
}

- (OFStream*)getBlob:(OFString*)blobId
{
    OFMutableString* url = [OFMutableString stringWithString: blobUrl];
    [url replaceOccurrencesOfString:@"{accountId}" withString:accountId];
    [url replaceOccurrencesOfString:@"{blobId}" withString:blobId];
    [url replaceOccurrencesOfString:@"{name}" withString:@"bytes"];
    [url replaceOccurrencesOfString:@"{type}"
                         withString:@"application/octet-stream"];

    [http setDelegate:nil];
    OFHTTPRequest* req =
        [OFHTTPRequest requestWithIRI:[OFIRI IRIWithString:url]];
    [req setHeaders:@{
        @"Content-Type" : @"application/json; charset=utf-8",
        @"Authorization" : [OFString stringWithFormat:@"Bearer %@", sessionKey]
    }];

    return [http performRequest:req];
}
@end
