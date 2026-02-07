import haxe.Http;
import haxe.DynamicAccess;
import haxe.io.Bytes;
import haxe.format.JsonPrinter;
import haxe.format.JsonParser;
import haxe.Exception;

using StringTools;

typedef MailboxData = {
	var id:String;
	var parentId:String;
	var name:String;
};

typedef MailboxGetResponse = {
	var notfound:Array<String>;
	var state:String;
	var accountId:String;
	var list:Array<MailboxData>;
};

typedef EmailQueryResponse = {
	var accountId:String;
	var ids:Array<String>;
	var collapseThreads:Bool;
	var canCalculateChanges:Bool;
	var position:Int;
	var queryState:String;
	var total:Null<Int>;
	var limit:Null<Int>;
};

typedef EmailChangesResponse = {
	var accountId:String;
	var oldState:String;
	var newState:String;
	var hasMoreChanges:Bool;
	var created:Array<String>;
	var updated:Array<String>;
	var destroyed:Array<String>;
};

typedef EmailGetResponse = {
	var accountId:String;
	var list:Array<Dynamic>;
	var notFound:Array<String>;
	var state:String;
};

typedef SingleMethodResponse<T> = {
	var sessionState:String;
	var method1:T;
};

typedef DoubleMethodResponse<T1, T2> = {
	var sessionState:String;
	var method1:T1;
	var method2:T2;
};

typedef GlobalCoreCapabilities = {
	var maxCallsInRequest:Int;
	var maxObjectsInGet:Int;
	var maxSizeUpload:Int;
	var maxSizeRequest:Int;
	var maxConcurrentRequests:Int;
};

typedef AccountMailCapabilities = {
	var maxMailboxesPerEmail:Int;
	var maxSizeMailboxName:Int;
	var maxSizeAttachmentsPerEmail:Int;
};

typedef Address = {
	var email:String;
	var name:Null<String>;
};

class JmapException extends Exception {
	public var description:String;
	public var type:String;

	public function new(type:String, description:String) {
		super('JmapException: $type, $description');
		this.description = description;
		this.type = type;
	}
}

class JmapHttpException extends Exception {
	public function new(msg:String) {
		super('JmapHttpException: $msg');
	}
}

class JmapApi {
	var emailQuerySortOptions:Array<String>;
	var sessionUrl:String;
	var blobUrl:String;
	var apiKey:String;
	var session:Dynamic;
	var account:Dynamic;
	var accountId:String;
	var globalCoreCapabilities:GlobalCoreCapabilities;
	var accountMailCapabilities:AccountMailCapabilities;

	public function new(sessionUrl:String, apiKey:String) {
		this.sessionUrl = sessionUrl;
		this.apiKey = apiKey;

		session = httpGet(sessionUrl);
		blobUrl = session.downloadUrl;
		var accounts:DynamicAccess<Dynamic> = session.accounts;
		accountId = accounts.keys().iterator().next();
		account = accounts[accountId];

		var globalCapabilities:DynamicAccess<Dynamic> = session.capabilities;
		trace("global capabilities", globalCapabilities);
		globalCoreCapabilities = globalCapabilities["urn:ietf:params:jmap:core"];

		var accountCapabilities:DynamicAccess<Dynamic> = account.accountCapabilities;
		trace("account capabilities", accountCapabilities);
		accountMailCapabilities = accountCapabilities["urn:ietf:params:jmap:mail"];
	}

	private function checkError(res:Dynamic) {
		for (m in (res.methodResponses : Array<Dynamic>)) {
			if (m[0] == "error")
				throw new JmapException(m[1].type, m[1].description);
		}
	}

	public function mailboxGet(properties:Null<Array<String>> = null):MailboxGetResponse {
		var res = httpGet(session.apiUrl, {
			"using": ["urn:ietf:params:jmap:core", "urn:ietf:params:jmap:mail"],
			methodCalls: [
				([
					"Mailbox/get",
					{
						accountId: accountId,
						ids: null,
						properties: properties
					},
					""
				] : Array<Dynamic>)
			]
		});

		return res.methodResponses[0][1];
	}

	public function getMaxObjectsInGet() {
		return globalCoreCapabilities.maxObjectsInGet;
	}

	public function emailChanges(params:Dynamic):EmailChangesResponse {
		params.accountId = accountId;

		var res:Dynamic = httpGet(session.apiUrl, {
			"using": ["urn:ietf:params:jmap:core", "urn:ietf:params:jmap:mail"],
			methodCalls: [(["Email/changes", params, ""] : Array<Dynamic>)]
		});
		checkError(res);
		return res.methodResponses[0][1];
	}

	public function emailQuery(params:Dynamic):EmailQueryResponse {
		params.accountId = accountId;

		var res:Dynamic = httpGet(session.apiUrl, {
			"using": ["urn:ietf:params:jmap:core", "urn:ietf:params:jmap:mail"],
			methodCalls: [(["Email/query", params, ""] : Array<Dynamic>),]
		});

		checkError(res);
		return res.methodResponses[0][1];
	}

	public function emailGet(params:Dynamic):EmailGetResponse {
		params.accountId = accountId;

		var res:Dynamic = httpGet(session.apiUrl, {
			"using": ["urn:ietf:params:jmap:core", "urn:ietf:params:jmap:mail"],
			methodCalls: [(["Email/get", params, ""] : Array<Dynamic>),]
		});

		checkError(res);
		return res.methodResponses[0][1];
	}

	public function emailQueryGet(position:Int, limit:Int, properties:Null<Array<String>> = null,
			bodyProperties:Null<Array<String>> = null):DoubleMethodResponse<EmailQueryResponse, EmailGetResponse> {
		var res:Dynamic = httpGet(session.apiUrl, {
			"using": ["urn:ietf:params:jmap:core", "urn:ietf:params:jmap:mail"],
			methodCalls: [
				([
					"Email/query",
					{
						accountId: accountId,
						position: position,
						limit: limit,
						collapseThreads: false,
						calculateTotal: true
					},
					"0"
				] : Array<Dynamic>),
				([
					"Email/get",
					{
						accountId: accountId,
						"#ids": {
							name: "Email/query",
							path: "/ids",
							resultOf: "0"
						},
						properties: properties,
						bodyProperties: bodyProperties,
					},
					"1"
				] : Array<Dynamic>)
			]
		});

		checkError(res);
		return {
			sessionState: res.sessionState,
			method1: res.methodResponses[0][1],
			method2: res.methodResponses[1][1]
		};
	}

	public function blobGet(blobId:String):Bytes {
		var url = blobUrl.replace("{accountId}", accountId)
			.replace("{blobId}", blobId)
			.replace("{name}", "bytes")
			.replace("{type}", "application/octet-stream");

		var req = new Http(url);
		req.addHeader("Authorization", "Bearer " + apiKey);
		req.addHeader("Accept", "application/octet-stream");
		req.onError = function(msg) {
			throw new JmapHttpException(msg);
		};

		req.request(false);
		return req.responseBytes;
	}

	private function httpGet(url:String, jsonOut:Dynamic = null):Dynamic {
		return http(false, url, jsonOut);
	}

	private function httpPost(url:String, jsonOut:Dynamic = null):Dynamic {
		return http(true, url, jsonOut);
	}

	private function http(isPost:Bool, url:String, jsonOut:Dynamic = null):Dynamic {
		var req = new Http(url);
		req.addHeader("Content-Type", "application/json; charset=utf-8");
		req.addHeader("Authorization", "Bearer " + apiKey);
		req.addHeader("Accept", "application/json");
		req.onError = function(msg) {
			throw new JmapHttpException(msg);
		};

		if (jsonOut != null)
			req.setPostData(JsonPrinter.print(jsonOut));

		req.request(isPost);
		return JsonParser.parse(req.responseData);
	}
}
