enum AccountRole { customer, vendor }

class Account {
  const Account({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.role,
  });
  final String id, firstName, lastName, email;
  final AccountRole role;
  String get name => '$firstName $lastName'.trim();
  Map<String, dynamic> toJson() => {
    'id': id,
    'firstName': firstName,
    'lastName': lastName,
    'email': email,
    'role': role.name,
  };
  factory Account.fromJson(Map<String, dynamic> json) => Account(
    id: json['id'],
    firstName: json['firstName'],
    lastName: json['lastName'],
    email: json['email'],
    role: AccountRole.values.byName(json['role']),
  );
}
