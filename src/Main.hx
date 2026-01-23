import haxe.DynamicAccess;
import haxe.Http;
import haxe.format.JsonPrinter;
import haxe.format.JsonParser;

class Main {
	static public function main() {
		var sessionUrl = "https://api.fastmail.com/jmap/session";
		var bearerId = "fmu1-5cce4054-e612734ea90f3a978b140b51d8499287-0-e30bd4457ca4e333b2761ac4ea493982";
		var jmap = new Jmap(sessionUrl, bearerId);

		// my $bearer_token = 'xyz1-123-321';
		// my $account_id = 'u2321401a'; # Retrieved from the session object, see above.
		// my $inbox_id = '...'; # Retrieved in another Mailbox/query
		//
		// my $res = $www->post(
		//   'https://api.fastmail.com/jmap/api/',
		//   'Content-Type'  => 'application/json; charset=utf-8',
		//   Authorization   => "Bearer $bearer_token",
		//   Content => encode_json({
		// using => [ "urn:ietf:params:jmap:core", "urn:ietf:params:jmap:mail" ],
		// methodCalls => [
		//   [ 'Email/query',
		// {
		//   accountId => $account_id,
		//   filter    => { inMailbox => $inbox_id },
		//   sort      => [ { property => "receivedAt", isAscending: JSON::false } ],
		//   limit     => 10,
		// },
		// 'a',
		//   ],
		// ],
		//   }),
		// );
		//
		// # Or Dumper or whatever you like for printing data structures!
		// print JSON->new->pretty( decode_json($res->decoded_content) );
	}
}
