import haxe.Json;
import thx.Set;

class Thread {
	public var id:String;
	public var messageIds:Set<String> = Set.createString();
	public var labels:Set<String> = Set.createString();
    public var newLabels:Set<String> = Set.createString();

	public function new(id:String):Void {
		this.id = id;
	}

    public function toString():String {
        return Json.stringify(this, null, " ");
    }
}
