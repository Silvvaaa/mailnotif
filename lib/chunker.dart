// Kódra szabott darabolás: sorokat tömörít max karakterig és max sorig; ha vágni kell,
// azt a kapcsos zárójel-mélység szerint legalacsonyabb pontnál teszi (blokk végén).
// shortcut: csak { } mélységet néz (Python/YAML behúzásra nem okos), kell-e: ha nem kapcsos nyelvet küldesz.
List<String> chunkText(String text, {int max = 200, int maxLines = 6}) {
  final lines = <String>[];
  for (final l in text.replaceAll(RegExp(r'^\n+|\s+$'), '').split('\n')) {
    lines.addAll(_wrap(l.trimRight(), max));
  }
  final depth = <int>[];
  var d = 0;
  for (final l in lines) {
    d += '{'.allMatches(l).length - '}'.allMatches(l).length;
    depth.add(d);
  }

  final out = <String>[];
  var s = 0;
  while (s < lines.length) {
    if (lines[s].trim().isEmpty) {
      s++;
      continue;
    }
    var len = 0, e = s;
    while (e < lines.length && e - s < maxLines && (e == s || len + 1 + lines[e].length <= max)) {
      len += lines[e].length + 1;
      e++;
    }
    if (e < lines.length) {
      // a darab második felében keresünk vágási pontot; döntetlennél a későbbit választjuk
      var best = e;
      for (var k = e - 1; k >= s + (e - s + 1) ~/ 2; k--) {
        if (depth[k - 1] < depth[best - 1]) best = k;
      }
      e = best;
    }
    out.add(lines.sublist(s, e).join('\n').trimRight());
    s = e;
  }
  return out;
}

// Túl hosszú sort szóköznél tör (ha nincs, keményen vág).
List<String> _wrap(String l, int max) {
  final r = <String>[];
  while (l.length > max) {
    var i = l.lastIndexOf(' ', max);
    if (i <= 0 || l.substring(0, i).trim().isEmpty) i = max;
    r.add(l.substring(0, i).trimRight());
    l = l.substring(i).trimLeft();
  }
  r.add(l);
  return r;
}
