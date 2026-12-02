import 'package:flutter_test/flutter_test.dart';
import 'package:mailnotif/chunker.dart';

String _strip(String s) => s.replaceAll(RegExp(r'\s'), '');

void main() {
  test('blokk végén vág, nem a második függvény közepén', () {
    const code = 'void a() {\n  x();\n  y();\n}\nvoid b() {\n  x();\n  y();\n}';
    expect(chunkText(code, max: 200, maxLines: 6), ['void a() {\n  x();\n  y();\n}', 'void b() {\n  x();\n  y();\n}']);
  });
  test('limitek tartva, tartalom nem vész el, behúzás marad', () {
    final code = List.generate(40, (i) => '    int v$i = $i;').join('\n');
    final c = chunkText(code);
    expect(c.every((x) => x.length <= 200 && x.split('\n').length <= 6), true);
    expect(c.first.startsWith('    int v0'), true);
    expect(c.join('\n'), code);
  });
  test('túl hosszú sor szóköznél törik, mindent megtart', () {
    final line = List.filled(60, 'word').join(' ');
    final c = chunkText(line, max: 50);
    expect(c.every((x) => x.length <= 50), true);
    expect(_strip(c.join()), _strip(line));
  });
  test('szóköz nélküli hosszú sor is darabolódik', () {
    expect(chunkText('x' * 25, max: 10).join(), 'x' * 25);
  });
}
