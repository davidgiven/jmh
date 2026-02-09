#include "globals.h"
#include "mailstore.h"

@implementation OFObject (isnil)
- (bool)isNotNil
{
    return true;
}
@end

@implementation OFNull (isnil)
- (bool)isNotNil
{
    return false;
}
@end

@interface Jmh : OFObject <OFApplicationDelegate>
@end

@implementation Jmh
- (void)applicationDidFinishLaunching:(OFNotification*)notification
{
    OFString* url = @ "https://api.fastmail.com/jmap/session";
    OFString* bearerId =
        @"fmu1-5cce4054-e612734ea90f3a978b140b51d8499287-0-"
        @"e30bd4457ca4e333b2761ac4ea493982";

    Mailstore* mailstore = [Mailstore createWithFile:@"test.db"
                                          sessionUrl:url
                                              apiKey:bearerId];
    [mailstore sync];

    [OFApplication terminate];
}
@end

OF_APPLICATION_DELEGATE(Jmh)