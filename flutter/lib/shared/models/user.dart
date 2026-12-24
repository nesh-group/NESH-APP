// customers/{number}
class NeshUser {
  final String number, name, email, address;

  NeshUser(this.number, Map raw)
      : name = '${raw['name'] ?? ''}',
        email = '${raw['email'] ?? ''}',
        address = '${raw['address'] ?? ''}';
}
