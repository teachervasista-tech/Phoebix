/// A business rule was broken by what the user entered. The message is shown to them as it is.
class RuleError implements Exception {
  const RuleError(this.message);

  final String message;

  @override
  String toString() => message;
}
