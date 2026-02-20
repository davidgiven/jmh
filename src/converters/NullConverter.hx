package converters;

class NullConverter<T> extends Converter<T, T> {
	public function hasNext():Bool
		return source.hasNext();

	public function next():T
		return source.next();
}
