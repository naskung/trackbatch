enum Carrier {
  flash('flash'),
  thailandPost('thailandpost'),
  kex('kex'),
  jt('jt'),
  spx('spx'),
  lex('lex'),
  ninjaVan('ninjavan'),
  best('best'),
  nim('nim'),
  other('other');

  const Carrier(this.code);

  final String code;

  static Carrier? fromCode(String? code) {
    for (final carrier in values) {
      if (carrier.code == code) {
        return carrier;
      }
    }
    return null;
  }
}
