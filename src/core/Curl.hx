package core;

import cpp.UInt8;
import cpp.SizeT;
import cpp.Char;
import cpp.Pointer;
import cpp.RawPointer;
import cpp.Star;
import cpp.Finalizable;
import cpp.NativeArray;
import cpp.Function;
import cpp.NativeString;
import haxe.Exception;
import thx.Set;
import scopes.Protect;
import haxe.io.BytesBuffer;
import haxe.io.Bytes;
import haxe.format.JsonPrinter;

@:include("curl/curl.h")
@:native("CURLM")
@:buildXml('<target id="haxe"><lib name="-lcurl"/></target>')
extern class RawCurlM {}

@:include("curl/curl.h")
@:native("CURL")
@:buildXml('<target id="haxe"><lib name="-lcurl"/></target>')
extern class RawCurl {}

@:include("curl/curl.h")
@:buildXml('<target id="haxe"><lib name="-lcurl"/></target>')
@:structAccess
@:native("CURLMsg")
extern class CURLMsg {
	var msg:Int;
	var easy_handle:Pointer<RawCurl>;

	public static inline var DONE = 1;
}

class CurlMException extends Exception {
	public function new(message:String, ?mcode:Int) {
		super('Curl exception: $message: $mcode');
	}
}

class CurlM {
	public static inline var CALL_MULTI_SOCKET = (-1);
	public static inline var OK = (0);
	public static inline var BAD_HANDLE = (1);
	public static inline var BAD_EASY_HANDLE = (2);
	public static inline var OUT_OF_MEMORY = (3);
	public static inline var INTERNAL_ERROR = (4);
	public static inline var BAD_SOCKET = (5);
	public static inline var UNKNOWN_OPTION = (6);
	public static inline var ADDED_ALREADY = (7);
	public static inline var RECURSIVE_API_CALL = (8);
	public static inline var WAKEUP_FAILURE = (9);
	public static inline var BAD_FUNCTION_ARGUMENT = (10);
	public static inline var ABORTED_BY_CALLBACK = (11);
	public static inline var UNRECOVERABLE_POLL = (12);

	public static function check(mcode:Int) {
		if (mcode != CurlM.OK)
			throw new CurlMException("curl error", mcode);
	}
}

class CurlMsg {}

class Transfer {
	static var callbackMap:Map<Int, Transfer> = [];

	public var index:Int;
	public var raw:Pointer<RawCurl>;

	var url:String;
	var acceptEncoding:Null<String>;
	var bearerAuth:Null<String>;
	var errorBuffer:Array<Char>;
	var postData:Dynamic = null;
	var bytesBuffer:BytesBuffer = new BytesBuffer();
	var onResultCallback:(data:Bytes, responseCode:Int) -> Void;

	public function new() {
		this.errorBuffer = NativeArray.create(untyped __cpp__("CURL_ERROR_SIZE"));
	}

	public function setUrl(url:String) {
		this.url = url;
		return this;
	}

	public function setBearerAuth(token:String) {
		this.bearerAuth = token;
		return this;
	}

	public function setJsonPostData(data:Dynamic) {
		this.postData = data;
		return this;
	}

	public function onResult(cb) {
		this.onResultCallback = cb;
		return this;
	}

	public function getError():String {
		return untyped __cpp__("{0}", errorBuffer.getBase());
	}

	static function writeCallbackStatic(ptr:RawPointer<UInt8>, size:SizeT, nmemb:SizeT, userdata:RawPointer<Void>):SizeT {
		var index:Int = untyped __cpp__("(intptr_t){0}", userdata);
		var transfer = callbackMap[index];
		return transfer.writeCallback(ptr, size * nmemb);
	}

	function writeCallback(ptr:RawPointer<UInt8>, count:SizeT):SizeT {
		var data:Array<UInt8> = [];
		data.resize(count);
		untyped __cpp__("memcpy({0}, {1}, {2})", data.getBase(), ptr, count);

		bytesBuffer.add(Bytes.ofData(data));
		return count;
	}

	public function complete() {
		untyped __cpp__("long rc");
		untyped __cpp__("curl_easy_getinfo({0}, CURLINFO_RESPONSE_CODE, &rc)", raw);

		var responseCode:Int = 0;
		untyped __cpp__("{0} = rc", responseCode);

		onResultCallback(bytesBuffer.getBytes(), responseCode);
	}

	public function attach(multi:Pointer<RawCurlM>) {
		if (raw == null) {
			raw = untyped __cpp__("curl_easy_init()");
			CurlM.check(untyped __cpp__('curl_easy_setopt({0}, CURLOPT_ACCEPT_ENCODING, "")', raw));
			CurlM.check(untyped __cpp__("curl_easy_setopt({0}, CURLOPT_ERRORBUFFER, {1})", raw, errorBuffer.getBase()));
			CurlM.check(untyped __cpp__("curl_easy_setopt({0}, CURLOPT_VERBOSE, 0)", raw));
			CurlM.check(untyped __cpp__("curl_easy_setopt({0}, CURLOPT_URL, (const char*){1})", raw, url));
			if (bearerAuth != null) {
				CurlM.check(untyped __cpp__("curl_easy_setopt({0}, CURLOPT_XOAUTH2_BEARER, (const char*){1})", raw, bearerAuth));
				CurlM.check(untyped __cpp__("curl_easy_setopt({0}, CURLOPT_HTTPAUTH, CURLAUTH_BEARER)", raw));
			}

			callbackMap[index] = this;
			CurlM.check(untyped __cpp__("curl_easy_setopt({0}, CURLOPT_WRITEFUNCTION, (void*){1})", raw, Function.fromStaticFunction(writeCallbackStatic)));
			CurlM.check(untyped __cpp__("curl_easy_setopt({0}, CURLOPT_WRITEDATA, (void*)(intptr_t){1})", raw, index));

			if (postData != null) {
				var jsonText = JsonPrinter.print(postData);
				CurlM.check(untyped __cpp__("curl_easy_setopt({0}, CURLOPT_POSTFIELDSIZE, {1})", raw, jsonText.length));
				CurlM.check(untyped __cpp__("curl_easy_setopt({0}, CURLOPT_COPYPOSTFIELDS, (const char*){1})", raw, jsonText));
				untyped __cpp__('static const curl_slist CONTENT_TYPE_JSON = {(char*)"Content-Type: application/json"}');
				CurlM.check(untyped __cpp__('curl_easy_setopt({0}, CURLOPT_HTTPHEADER, &CONTENT_TYPE_JSON)', raw));
			}
		}
		CurlM.check(untyped __cpp__("curl_multi_add_handle({0}, {1})", multi, raw));
	}

	public function detach(multi:Pointer<RawCurlM>) {
		if (raw != null) {
			untyped __cpp__("curl_multi_remove_handle({0}, {1})", multi, raw);
			untyped __cpp__("curl_easy_cleanup({0})", raw);
			raw = null;

			callbackMap[index] = null;
		}
	}
}

@:include("curl/curl.h")
@:buildXml('<target id="haxe"><lib name="-lcurl"/></target>')
class Curl extends Finalizable {
	var transferIndex = 0;
	var transfers:Map<Transfer, Bool> = [];
	var multi:Pointer<RawCurlM> = untyped __cpp__("curl_multi_init()");
	var maxTotalConnections:Int = 0;

	override public function finalize() {
		untyped __cpp__("curl_multi_cleanup({0})", multi);
	}

	public function setMaxTotalConnections(max:Int) {
		maxTotalConnections = max;
		return this;
	}

	public function addTransfer(transfer:Transfer) {
		transfer.index = transferIndex++;
		transfers[transfer] = true;
		transfer.attach(multi);
		return this;
	}

	public function removeTransfer(transfer:Transfer) {
		transfers.remove(transfer);
		transfer.detach(multi);
		return this;
	}

	public function execute(?idle:() -> Void) {
		CurlM.check(untyped __cpp__("curl_multi_setopt({0}, CURLMOPT_PIPELINING, CURLPIPE_MULTIPLEX)", multi));
		if (maxTotalConnections != 0)
			CurlM.check(untyped __cpp__("curl_multi_setopt({0}, CURLMOPT_MAX_TOTAL_CONNECTIONS, {1})", multi, maxTotalConnections));

		Protect.protect({
			while (true) {
				var runningHandles:Int = 1;
				CurlM.check(untyped __cpp__("curl_multi_perform({0}, &{1})", multi, runningHandles));

				var numMessages:Int = 0;
				var message:Star<CURLMsg> = untyped __cpp__("curl_multi_info_read({0}, &{1})", multi, numMessages);
				if (message != null) {
					if (message.msg == CURLMsg.DONE) {
						var raw = message.easy_handle;
						for (t => _ in transfers)
							if (t.raw == raw) {
								t.complete();
								t.detach(multi);
							}
					}
				} else {
					if (runningHandles != 0)
						CurlM.check(untyped __cpp__("curl_multi_poll({0}, NULL, 0, 1000, NULL)", multi));
					else
						break;
				}
			}
		}, {
			for (t => _ in transfers)
				removeTransfer(t);
		});
	}
}
