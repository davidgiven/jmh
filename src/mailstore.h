#pragma once

@interface Mailstore : OFObject
+ (Mailstore*)createWithFile:(OFString*)filename sessionUrl:(OFString*)sessionUrl apiKey:(OFString*)apiKey;
- (void)sync;

- (OFString*)getVariable:(OFString*)key;
- (void)setVariable:(OFString*)key toValue:(OFString*)value;
@end
