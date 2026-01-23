import haxe.Http;
import haxe.DynamicAccess;
import haxe.format.JsonPrinter;
import haxe.format.JsonParser;

typedef JmapOverallResponse = {
	var methodResponses:Array<Dynamic>;
    var sessionState:String;
};

typedef Mailbox = {
    var id: String;
    var parentId: String;
    var name: String;
};

typedef MailboxGetResponse = {
    var notfound:Array<String>;
    var state: String;
    var accountId: String;
    var list: Array<Mailbox>;
};

class JmapApi {
	var sessionUrl:String;
	var apiKey:String;
	var session:Dynamic;
	var account:Dynamic;
	var accountId:String;

	public function new(sessionUrl:String, apiKey:String) {
		this.sessionUrl = sessionUrl;
		this.apiKey = apiKey;

		session = httpGet(sessionUrl);
		var accounts:DynamicAccess<Dynamic> = session.accounts;
		accountId = accounts.keys().iterator().next();
		account = accounts[accountId];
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
			throw "http error";
		};

		if (jsonOut != null)
			req.setPostData(JsonPrinter.print(jsonOut));

		req.request(isPost);
		return JsonParser.parse(req.responseData);
	}
}
