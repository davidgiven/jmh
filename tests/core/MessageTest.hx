package core;

import utest.Assert;
import haxe.io.Bytes;
import converters.BytesSource;

using StringTools;
using core.Utils;
using thx.Iterators;

function toTestBytes(s:String) {
    return Bytes.ofString(s.replace("\n", "\r\n"));
}

final LEAF = toTestBytes('From: Some One <someone@example.com>
MIME-Version: 1.0
Content-Type: multipart/mixed;
    boundary="XXXXboundary text"

This is a multipart message in MIME format.

--XXXXboundary text
Content-Type: text/plain

this is the body text

--XXXXboundary text
Content-Type: text/plain;
Content-Disposition: attachment;
   filename="test.txt"

this is the attachment text

--XXXXboundary text--
');

final NO_CONTENT = toTestBytes('From: Some One <someone@example.com>
MIME-Version: 1.0
Content-Type: multipart/mixed;
    boundary="XXXXboundary text"
');

class MessageTest extends TestCase {
    public function testLoad() {
        var res = new Message(LEAF);

        Assert.same([
            {name: "From", value: "Some One <someone@example.com>"},
            {
                name: "MIME-Version",
                value: "1.0"
            },
            {
                name: "Content-Type",
                value: 'multipart/mixed;\n    boundary="XXXXboundary text"'
            },
        ], res.getHeaders());

        var s = res.getContent().toString().replace("\r","");
        Assert.same('This is a multipart message in MIME format.

--XXXXboundary text
Content-Type: text/plain

this is the body text

--XXXXboundary text
Content-Type: text/plain;
Content-Disposition: attachment;
   filename="test.txt"

this is the attachment text

--XXXXboundary text--
',s);
    }

    public function testLoadNoContent(){
        var res = new Message(NO_CONTENT);

        Assert.same([
            {name: "From", value: "Some One <someone@example.com>"},
            {
                name: "MIME-Version",
                value: "1.0"
            },
            {
                name: "Content-Type",
                value: 'multipart/mixed;\n    boundary="XXXXboundary text"'
            },
        ], res.getHeaders());

        Assert.same(0, res.getContent().toString().length);
    }
}
