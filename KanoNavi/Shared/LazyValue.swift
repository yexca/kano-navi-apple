/// A value built when it is first read, then kept.
///
/// SwiftUI runs a view's `init` each time its parent is drawn and keeps only
/// the first `@State` value it makes. A view whose model costs something to
/// build, such as one that reads the cache, holds the model in this, so it is
/// built once, and while the view itself is drawn rather than its parent,
/// which would otherwise be drawn again for what the model reads of itself.
final class LazyValue<Value> {
    private enum Storage {
        case unbuilt(() -> Value)
        case built(Value)
    }

    private var storage: Storage

    init(_ build: @escaping () -> Value) {
        storage = .unbuilt(build)
    }

    var value: Value {
        switch storage {
        case .built(let value):
            return value
        case .unbuilt(let build):
            let value = build()
            storage = .built(value)
            return value
        }
    }
}
