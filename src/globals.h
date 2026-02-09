#pragma once
#include <ObjFW/ObjFW.h>

@interface OFObject (nilchecking)
- (bool)isNotNil;
@end

