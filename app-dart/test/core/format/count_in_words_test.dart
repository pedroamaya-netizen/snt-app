import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/format/count_in_words.dart';

void main() {
  test('small counts are written in words, like the design', () {
    expect(countInWords(3), 'Tres');
    expect(countInWords(10), 'Diez');
    expect(countInWords(1), 'Un');
    expect(countInWords(0), 'Ningún');
  });

  test('the feminine form fits «notificación»', () {
    expect(countInWords(1, feminine: true), 'Una');
    expect(countInWords(0, feminine: true), 'Ninguna');
    expect(countInWords(2, feminine: true), 'Dos');
  });

  test('from eleven on it uses digits', () {
    expect(countInWords(11), '11');
    expect(countInWords(250), '250');
  });

  test('inside a sentence it goes in lowercase', () {
    expect(
      countInWords(1, feminine: true, capitalized: false),
      'una',
    );
    expect(countInWords(12, capitalized: false), '12');
  });
}
