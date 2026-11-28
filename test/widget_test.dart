import 'package:flutter_test/flutter_test.dart';
import 'package:stackd/util.dart';

void main() {
  test('inr groups digits Indian style', () {
    expect(inr(1234567), '₹12,34,567');
    expect(inr(950), '₹950');
    expect(inr(123456), '₹1,23,456');
  });
}
