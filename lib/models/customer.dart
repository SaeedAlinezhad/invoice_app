class Customer {
  String id;
  String name;
  String company;
  String address;
  String email;
  String phone;
  String taxId;
  String registrationNumber;
  String notes;

  Customer({required this.id, required this.name, this.company = '', this.address = '', this.email = '', this.phone = '', this.taxId = '', this.registrationNumber = '', this.notes = ''});

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'company': company,
        'address': address,
        'email': email,
        'phone': phone,
        'tax_id': taxId,
        'registration_number': registrationNumber,
        'notes': notes,
      };

  factory Customer.fromMap(Map<String, dynamic> m) => Customer(
        id: m['id'] as String,
        name: m['name'] as String,
        company: m['company'] as String? ?? '',
        address: m['address'] as String? ?? '',
        email: m['email'] as String? ?? '',
        phone: m['phone'] as String? ?? '',
        taxId: m['tax_id'] as String? ?? '',
        registrationNumber: m['registration_number'] as String? ?? '',
        notes: m['notes'] as String? ?? '',
      );
}
