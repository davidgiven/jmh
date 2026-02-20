package converters;

class IterableSource<T> extends IteratorSource<T>{
    public function new(iterable:Iterable<T>){
        super(iterable.iterator());
    }
}
