class User {
  final int? id;
  final String nickname;
  final String password;
  final String gender;
  final int age;
  final String? character;
  final int? isNew;
  final String? createdAt;

  User({
    this.id,
    required this.nickname,
    required this.password,
    required this.gender,
    required this.age,
    this.character,
    this.isNew,
    this.createdAt,
  });

  User copyWith({
    int? id,
    String? nickname,
    String? password,
    String? gender,
    int? age,
    String? character,
    int? isNew,
    String? createdAt,
  }) {
    return User(
      id: id ?? this.id,
      nickname: nickname ?? this.nickname,
      password: password ?? this.password,
      gender: gender ?? this.gender,
      age: age ?? this.age,
      character: character ?? this.character,
      isNew: isNew ?? this.isNew,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'] as int?,
      nickname: map['nickname'] ?? 'User',
      password: map['password'] ?? '',
      gender: map['gender'] ?? 'Male',
      age: map['age'] ?? 0,
      character: map['character'] as String?,
      isNew: map['isNew'] as int?,
      createdAt: map['created_at'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nickname': nickname,
      'password': password,
      'gender': gender,
      'age': age,
      'character': character,
      'isNew': isNew,
      'created_at': createdAt,
    };
  }
}

