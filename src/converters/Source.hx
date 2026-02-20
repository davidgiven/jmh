package converters;

interface Source<T> {
    public function hasNext():Bool;
    public function next():T;
}
