import 'package:flutter_test/flutter_test.dart';
import 'package:whisgo/features/card/cinko.dart';

void main() {
  test('hiç kare kapanmadıysa çinko yok', () {
    expect(findCinkos({}, 4), isEmpty);
  });

  test('sıra tamamlanmadan çinko olmaz', () {
    expect(findCinkos({0, 1, 2}, 4), isEmpty);
  });

  test('ilk satır dolunca çinko olur', () {
    expect(findCinkos({0, 1, 2, 3}, 4), {'row_0'});
  });

  test('ilk sütun dolunca çinko olur', () {
    expect(findCinkos({0, 4, 8, 12}, 4), {'col_0'});
  });

  test('çapraz sayılmaz', () {
    expect(findCinkos({0, 5, 10, 15}, 4), isEmpty);
  });

  test('satır sonundan alt satıra taşan kareler çinko olmaz', () {
    expect(findCinkos({2, 3, 4, 5}, 4), isEmpty);
  });

  test('bir kare hem satırı hem sütunu bitirirse iki çinko olur', () {
    expect(findCinkos({0, 1, 2, 3, 4, 8, 12}, 4), {'row_0', 'col_0'});
  });

  test('3x3 kartta da çalışır', () {
    expect(findCinkos({3, 4, 5}, 3), {'row_1'});
  });

  test('kart tamamen dolunca bütün sıralar çinkodur', () {
    final all = {for (var i = 0; i < 16; i++) i};
    expect(findCinkos(all, 4).length, 8);
  });
}
