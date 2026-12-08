/// Exact fractions for money maths.
///
/// Prices, percentages and GST rates are all decimals with few places, so every intermediate amount of a
/// bill is an exact fraction. Working in fractions and rounding only where a figure is shown or stored
/// means a bill never drifts by a paisa because of binary floating point.
class Exact implements Comparable<Exact> {
  Exact._(this.numerator, this.denominator);

  /// numerator / denominator, reduced, with a positive denominator.
  factory Exact(BigInt numerator, [BigInt? denominator]) {
    var n = numerator;
    var d = denominator ?? BigInt.one;
    if (d == BigInt.zero) throw ArgumentError('Division by zero');
    if (d.isNegative) {
      n = -n;
      d = -d;
    }
    final g = n.gcd(d);
    return g > BigInt.one ? Exact._(n ~/ g, d ~/ g) : Exact._(n, d);
  }

  factory Exact.integer(int value) => Exact._(BigInt.from(value), BigInt.one);

  /// A decimal number as text: '12', '-3.5', '33.33', '1e-7', '2.5E+3'.
  factory Exact.parse(String text) {
    final match = _decimal.firstMatch(text.trim());
    if (match == null) throw FormatException('Not a number', text);
    final sign = match.group(1) == '-' ? -1 : 1;
    final whole = match.group(2) ?? '';
    final fraction = match.group(3) ?? '';
    final exponent = int.parse(match.group(4) ?? '0');
    if (whole.isEmpty && fraction.isEmpty) throw FormatException('Not a number', text);
    var numerator = BigInt.parse('${whole.isEmpty ? '0' : whole}$fraction') * BigInt.from(sign);
    var denominator = BigInt.from(10).pow(fraction.length);
    if (exponent > 0) numerator *= BigInt.from(10).pow(exponent);
    if (exponent < 0) denominator *= BigInt.from(10).pow(-exponent);
    return Exact(numerator, denominator);
  }

  /// The decimal a number is written as (Dart prints doubles in their shortest form, like Python).
  factory Exact.of(num value) {
    if (value is int) return Exact.integer(value);
    if (!value.isFinite) throw FormatException('Not a finite number', '$value');
    return Exact.parse(value.toString());
  }

  static final _decimal = RegExp(r'^([+-]?)(\d*)(?:\.(\d*))?(?:[eE]([+-]?\d+))?$');
  static final zero = Exact.integer(0);
  static final one = Exact.integer(1);
  static final hundred = Exact.integer(100);

  final BigInt numerator;
  final BigInt denominator;

  Exact operator +(Exact other) =>
      Exact(numerator * other.denominator + other.numerator * denominator, denominator * other.denominator);
  Exact operator -(Exact other) =>
      Exact(numerator * other.denominator - other.numerator * denominator, denominator * other.denominator);
  Exact operator *(Exact other) => Exact(numerator * other.numerator, denominator * other.denominator);
  Exact operator /(Exact other) => Exact(numerator * other.denominator, denominator * other.numerator);
  Exact operator -() => Exact._(-numerator, denominator);

  Exact times(int value) => this * Exact.integer(value);
  Exact over(int value) => this / Exact.integer(value);

  bool get isZero => numerator == BigInt.zero;
  bool get isNegative => numerator.isNegative;

  @override
  int compareTo(Exact other) => (numerator * other.denominator).compareTo(other.numerator * denominator);
  bool operator <(Exact other) => compareTo(other) < 0;
  bool operator <=(Exact other) => compareTo(other) <= 0;
  bool operator >(Exact other) => compareTo(other) > 0;
  bool operator >=(Exact other) => compareTo(other) >= 0;

  @override
  bool operator ==(Object other) =>
      other is Exact && numerator == other.numerator && denominator == other.denominator;
  @override
  int get hashCode => Object.hash(numerator, denominator);

  Exact min(Exact other) => this <= other ? this : other;
  Exact max(Exact other) => this >= other ? this : other;

  /// Largest integer not above this value.
  int floor() {
    final q = numerator ~/ denominator; // truncates toward zero
    final exact = q * denominator == numerator;
    return (numerator.isNegative && !exact ? q - BigInt.one : q).toInt();
  }

  /// Nearest integer; halves go away from zero (₹0.125 → 13 paise), as a shop expects.
  int roundHalfUp() {
    final twice = numerator.abs() * BigInt.two + denominator;
    final rounded = twice ~/ (denominator * BigInt.two);
    return (numerator.isNegative ? -rounded : rounded).toInt();
  }

  double toDouble() => numerator.toDouble() / denominator.toDouble();

  @override
  String toString() => denominator == BigInt.one ? '$numerator' : '$numerator/$denominator';
}
