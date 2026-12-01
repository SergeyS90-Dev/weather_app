class UserProfile {
  const UserProfile({
    required this.name,
    required this.city,
    required this.about,
    this.photoBase64,
  });
  const UserProfile.empty()
    : name = '',
      city = '',
      about = '',
      photoBase64 = null;

  final String name;
  final String city;
  final String about;
  final String? photoBase64;
  bool get isComplete => name.trim().isNotEmpty && city.trim().isNotEmpty;

  UserProfile withPhoto(String? photo) =>
      UserProfile(name: name, city: city, about: about, photoBase64: photo);

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final name = json['name'];
    final city = json['city'];
    final about = json['about'];
    if (name is! String || city is! String || about is! String) {
      throw const FormatException('Некорректные данные профиля');
    }
    final photo = json['photoBase64'];
    if (photo != null && photo is! String) {
      throw const FormatException('Некорректный тип фотографии');
    }
    return UserProfile(
      name: name.trim(),
      city: city.trim(),
      about: about.trim(),
      photoBase64: photo is String ? photo : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'city': city,
    'about': about,
    if (photoBase64 != null) 'photoBase64': photoBase64,
  };
}
