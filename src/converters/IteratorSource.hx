package converters;

import haxe.io.Eof;

class IteratorSource<T> implements Source<T> {
	var iterator:Iterator<T>;

	public function new(iterator:Iterator<T>) {
		this.iterator = iterator;
	}

    public function hasNext():Bool
        return iterator.hasNext();

	public function next():T
		return iterator.next();
}
