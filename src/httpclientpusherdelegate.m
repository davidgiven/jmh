#include "globals.h"
#include "httpclientpusherdelegate.h"

@implementation HttpClientPusherDelegate
{
    OFString* _data;
}

+ (HttpClientPusherDelegate*)withData: (OFString*) data
{
    HttpClientPusherDelegate* new = [[HttpClientPusherDelegate alloc]init];
    new->_data = data;
    return new;
}

- (void)client:(OFHTTPClient*)client
    didPerformRequest:(OFHTTPRequest*)request
             response:(OFHTTPResponse*)response
            exception:(id)exception
{
}

- (void)client:(OFHTTPClient*)client
    didCreateTCPSocket:(OFTCPSocket*)TCPSocket
               request:(OFHTTPRequest*)request
{
}

- (void)client:(OFHTTPClient*)client
    didCreateTLSStream:(OFTLSStream*)TLSStream
               request:(OFHTTPRequest*)request
{
}

- (void)client:(OFHTTPClient*)client
    wantsRequestBody:(OFStream*)requestBody
             request:(OFHTTPRequest*)request
{
    [requestBody writeString:_data];
}

- (void)client:(OFHTTPClient*)client
    didReceiveHeaders:(OFDictionary OF_GENERIC(OFString*, OFString*) *)headers
           statusCode:(short)statusCode
              request:(OFHTTPRequest*)request
{
}

- (bool)client:(OFHTTPClient*)client
    shouldFollowRedirectToIRI:(OFIRI*)IRI
                   statusCode:(short)statusCode
                      request:(OFHTTPRequest*)request
                     response:(OFHTTPResponse*)response
{
    return true;
}
@end