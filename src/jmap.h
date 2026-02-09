#pragma once

@interface JmapException : OFException
@property(readonly) OFString* code;
+ withDescription:(OFString*)description andCode:(OFString*)code;
@end

@interface JmapHttpException : JmapException
+ (void)throwWithStatusCode:(int)statusCode;
@end

@interface Jmap : OFObject
@property (readonly) int maxObjectsInGet;

+ (Jmap*)toUrl:(OFString*)url withApiKey:(OFString*)key;
- (id)methodCall:(OFString*)name withParams:(id)params;
- (OFStream*)getBlob:(OFString*)blobId;
@end
