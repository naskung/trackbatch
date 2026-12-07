enum Carrier {
  flash('flash'),
  thailandPost('thailandpost');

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
