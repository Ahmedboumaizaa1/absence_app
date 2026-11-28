const _short = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];

String _two(int n) => n.toString().padLeft(2, '0');

String hm(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';
String dmy(DateTime d) => '${_two(d.day)}/${_two(d.month)}';
String dayLabel(DateTime d) => '${_short[d.weekday - 1]} ${dmy(d)}';
bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
