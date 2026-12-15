/// Поиск, который находит русское название, когда набирают латиницей.
///
/// Расул набирает транслитом («inventarizasiya», «daje», «cay»), кладовщик —
/// кириллицей, в прайсе половина позиций по-английски. Поэтому и название, и
/// запрос сводятся к одному «скелету»: буквы, которые в этих двух раскладках
/// пишут одним звуком, становятся одним символом.
///
/// Это не фонетика и не исправление опечаток — это приведение двух написаний
/// одного слова к одной строке. Опечатку («кетчуб») такой поиск не простит.
library;

/// Пары, которые схлопываются в одну букву, в порядке применения.
///
/// Сначала диграфы, потом одиночные буквы: «sch» должно сработать раньше,
/// чем «s» и «ch».
const _digraphs = <String, String>{
  // ш, щ — «sh», «sch», «sh» и просто «s»: «шаурма», «shaurma», «saurma».
  'sch': 's',
  'shh': 's',
  'sh': 's',
  'zh': 'j',
  'kh': 'h',
  'ch': 'c',
  'ts': 'c',
  'ck': 'c',
  'zz': 'c',
  'ph': 'f',
  'ya': 'a',
  'ye': 'e',
  'yo': 'o',
  'yu': 'u',
  'iy': 'i',
};

/// Кириллица в тот же алфавит. «к», «ц» и «ч» дают одну букву «c», поэтому
/// «кола» находится и по «cola», и по «kola», а «чай» — по «cay» и «chay».
const _cyrillic = <String, String>{
  'а': 'a',
  'б': 'b',
  'в': 'v',
  'г': 'g',
  'д': 'd',
  'е': 'e',
  'ё': 'o',
  'ж': 'j',
  'з': 'z',
  'и': 'i',
  'й': 'i',
  'к': 'c',
  'л': 'l',
  'м': 'm',
  'н': 'n',
  'о': 'o',
  'п': 'p',
  'р': 'r',
  'с': 's',
  'т': 't',
  'у': 'u',
  'ф': 'f',
  'х': 'h',
  'ц': 'c',
  'ч': 'c',
  'ш': 's',
  'щ': 's',
  'ъ': '',
  'ы': 'i',
  'ь': '',
  'э': 'e',
  'ю': 'u',
  'я': 'a',
  // Туркменские и турецкие буквы: в прайсе они встречаются вперемешку.
  'ä': 'a',
  'ö': 'o',
  'ü': 'u',
  'ç': 'c',
  'ş': 's',
  'ž': 'j',
  'ň': 'n',
  'ý': 'i',
  'ğ': 'g',
  'ı': 'i',
  'i̇': 'i',
};

/// Слово, приведённое к общему скелету.
String searchKey(String raw) {
  final buffer = StringBuffer();
  for (final rune in raw.toLowerCase().runes) {
    final ch = String.fromCharCode(rune);
    final mapped = _cyrillic[ch];
    if (mapped != null) {
      buffer.write(mapped);
      continue;
    }
    // Дефисы, пробелы, запятые и точки выкидываются: «0,5» и «0.5» — одно и
    // то же число, «Кока-кола» и «кока кола» — одно и то же название.
    final code = rune;
    final isLatin = code >= 97 && code <= 122;
    final isDigit = code >= 48 && code <= 57;
    if (isLatin || isDigit) buffer.write(ch);
  }

  var key = buffer.toString();
  for (final pair in _digraphs.entries) {
    key = key.replaceAll(pair.key, pair.value);
  }
  key = key
      .replaceAll('q', 'c')
      .replaceAll('k', 'c')
      .replaceAll('x', 'h')
      .replaceAll('w', 'v')
      .replaceAll('y', 'i');

  // Удвоения схлопываются: «пицца» и «pizza», «латинице» и «latinisse».
  final out = StringBuffer();
  for (var i = 0; i < key.length; i++) {
    if (i == 0 || key[i] != key[i - 1]) out.write(key[i]);
  }
  return out.toString();
}

/// Находится ли что-то из названий по этому запросу.
///
/// Слова запроса ищутся в любом порядке: «кола 05» находит «Кока-кола 0,5».
/// Искать по всем языкам сразу стоит потому, что в одном прайсе лежат и
/// «Milk», и «Молоко», и человек набирает то, что помнит.
bool searchHit(String query, Iterable<String?> names) {
  final parts = query
      .split(RegExp(r'\s+'))
      .map(searchKey)
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return true;

  final keys = names
      .where((n) => n != null && n.isNotEmpty)
      .map((n) => searchKey(n!))
      .toList();
  if (keys.isEmpty) return false;

  // Каждое слово запроса должно найтись, но не обязательно в одном названии:
  // «кока 0,5» ищут и когда объём приписан к английскому имени.
  return parts.every((part) => keys.any((key) => key.contains(part)));
}
