part of 'facade.dart';

/// A synchronous, non-listening view for navigation and lifecycle decisions.
///
/// Flutter selects private inherited types for routes, themes and localization.
/// Preserve Flutter's selection logic and replace only dependency registration
/// with public snapshot reads. Never store this view or pass it to a builder.
/// Render-time lookups must continue to use the actual Element.
final class _CCNavigationLookup implements BuildContext {
  /// Borrows the mounted context only for the duration of the lookup.
  const _CCNavigationLookup(this._source);

  /// The real Element supplies all tree traversal and diagnostics.
  final BuildContext _source;

  @override
  /// Selects the same nearest inherited value without registering a listener.
  T? dependOnInheritedWidgetOfExactType<T extends InheritedWidget>({
    Object? aspect,
  }) => _source.getInheritedWidgetOfExactType<T>();

  @override
  /// Aspect-based lookups have already located their inherited element.
  InheritedWidget dependOnInheritedElement(
    InheritedElement ancestor, {
    Object? aspect,
  }) => ancestor.widget as InheritedWidget;

  @override
  /// Preserves explicit snapshot reads.
  T? getInheritedWidgetOfExactType<T extends InheritedWidget>() =>
      _source.getInheritedWidgetOfExactType<T>();

  @override
  /// Preserves inherited model selection across ancestor boundaries.
  InheritedElement?
  getElementForInheritedWidgetOfExactType<T extends InheritedWidget>() =>
      _source.getElementForInheritedWidgetOfExactType<T>();

  @override
  /// Uses the caller's Widget identity.
  Widget get widget => _source.widget;

  @override
  /// Keeps the caller's build ownership.
  BuildOwner? get owner => _source.owner;

  @override
  /// Preserves Flutter's lifetime checks.
  bool get mounted => _source.mounted;

  @override
  /// Preserves build-phase diagnostics.
  bool get debugDoingBuild => _source.debugDoingBuild;

  @override
  /// Uses the original render subtree.
  RenderObject? findRenderObject() => _source.findRenderObject();

  @override
  /// Preserves layout-phase checks on size reads.
  Size? get size => _source.size;

  @override
  /// Resolves Widget ancestry from the original position.
  T? findAncestorWidgetOfExactType<T extends Widget>() =>
      _source.findAncestorWidgetOfExactType<T>();

  @override
  /// Resolves the nearest State in the caller's tree.
  T? findAncestorStateOfType<T extends State>() =>
      _source.findAncestorStateOfType<T>();

  @override
  /// Preserves root State resolution across nested Navigators.
  T? findRootAncestorStateOfType<T extends State>() =>
      _source.findRootAncestorStateOfType<T>();

  @override
  /// Resolves rendering ancestors from the original position.
  T? findAncestorRenderObjectOfType<T extends RenderObject>() =>
      _source.findAncestorRenderObjectOfType<T>();

  @override
  /// Visits the caller's ancestor chain without introducing a synthetic node.
  void visitAncestorElements(ConditionalElementVisitor visitor) =>
      _source.visitAncestorElements(visitor);

  @override
  /// Preserves Flutter's restrictions on child traversal during build.
  void visitChildElements(ElementVisitor visitor) =>
      _source.visitChildElements(visitor);

  @override
  /// Keeps notification routing attached to the caller's tree.
  void dispatchNotification(Notification notification) =>
      _source.dispatchNotification(notification);

  @override
  /// Reports the actual Element in Flutter errors.
  DiagnosticsNode describeElement(
    String name, {
    DiagnosticsTreeStyle style = DiagnosticsTreeStyle.errorProperty,
  }) => _source.describeElement(name, style: style);

  @override
  /// Reports the actual Widget in Flutter errors.
  DiagnosticsNode describeWidget(
    String name, {
    DiagnosticsTreeStyle style = DiagnosticsTreeStyle.errorProperty,
  }) => _source.describeWidget(name, style: style);

  @override
  /// Retains the caller's missing-ancestor diagnostics.
  List<DiagnosticsNode> describeMissingAncestor({
    required Type expectedAncestorType,
  }) => _source.describeMissingAncestor(
    expectedAncestorType: expectedAncestorType,
  );

  @override
  /// Identifies the original Widget ownership chain.
  DiagnosticsNode describeOwnershipChain(String name) =>
      _source.describeOwnershipChain(name);
}
