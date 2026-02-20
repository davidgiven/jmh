package converters;

abstract class Converter<FromT, ToT> implements Source<ToT> {
	var source:Source<FromT>;

	public function new(source:Source<FromT>) {
		this.source = source;
	}
}
