class Inquiry {
  final int id;
  final int property;
  final String? name;
  final String? email;
  final String? phone;
  final String? message;
  final DateTime? createdAt;

  Inquiry({
    required this.id,
    required this.property,
    this.name,
    this.email,
    this.phone,
    this.message,
    this.createdAt,
  });

  factory Inquiry.fromJson(Map<String, dynamic> j) {
    return Inquiry(
      id: (j['id'] as num).toInt(),
      property: (j['property'] as num).toInt(),
      name: j['name'] as String?,
      email: j['email'] as String?,
      phone: j['phone'] as String?,
      message: j['message'] as String?,
      createdAt:
          j['created_at'] != null ? DateTime.tryParse(j['created_at']) : null,
    );
  }
}

class InquiryCreate {
  final int property;
  final String name;
  final String? email;
  final String? phone;
  final String? message;

  InquiryCreate({
    required this.property,
    required this.name,
    this.email,
    this.phone,
    this.message,
  });

  Map<String, dynamic> toJson() => {
        'property_id': property,
        'name': name,
        if (email != null) 'email': email,
        if (phone != null) 'phone': phone,
        if (message != null) 'message': message,
      };
}
