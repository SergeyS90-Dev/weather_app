import 'user_profile.dart';
import 'weather.dart';

const localAuthorId = 'local-user';

class PostAuthor {
  const PostAuthor({
    required this.id,
    required this.name,
    required this.city,
    required this.about,
  });
  final String id;
  final String name;
  final String city;
  final String about;

  factory PostAuthor.local(UserProfile profile, {String uid = localAuthorId}) =>
      PostAuthor(
        id: uid,
        name: profile.name.isEmpty ? 'Вы' : profile.name,
        city: profile.city,
        about: profile.about,
      );

  factory PostAuthor.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final city = json['city'];
    final about = json['about'];
    if (id is! String ||
        id.trim().isEmpty ||
        name is! String ||
        name.trim().isEmpty ||
        city is! String ||
        about is! String) {
      throw const FormatException('Некорректный автор записи');
    }
    return PostAuthor(id: id, name: name, city: city, about: about);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'city': city,
    'about': about,
  };
  UserProfile get profile => UserProfile(name: name, city: city, about: about);
}

class WeatherPost {
  const WeatherPost({
    required this.id,
    required this.author,
    required this.weather,
    required this.city,
    required this.comment,
    required this.createdAt,
    this.localOrder = 0,
  });
  final String id;
  final PostAuthor author;
  final Weather weather;
  final String city;
  final String comment;
  final DateTime createdAt;
  final int localOrder;
  bool isOwn(String uid) => author.id == uid;

  factory WeatherPost.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final city = json['city'];
    final comment = json['comment'];
    final time = json['createdAt'];
    final createdAt = time is String ? DateTime.tryParse(time) : null;
    final localOrder = json['localOrder'] ?? 0;
    final author = json['author'];
    final weather = json['weather'];
    if (id is! String ||
        id.trim().isEmpty ||
        city is! String ||
        city.trim().isEmpty ||
        comment is! String ||
        comment.trim().isEmpty ||
        createdAt == null ||
        !createdAt.isUtc ||
        localOrder is! int ||
        localOrder < 0 ||
        author is! Map<String, dynamic> ||
        weather is! Map<String, dynamic>) {
      throw const FormatException('Некорректная запись о погоде');
    }
    return WeatherPost(
      id: id,
      author: PostAuthor.fromJson(author),
      weather: Weather.fromJson(weather),
      city: city,
      comment: comment,
      createdAt: createdAt,
      localOrder: localOrder,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'author': author.toJson(),
    'weather': weather.toJson(),
    'city': city,
    'comment': comment,
    'createdAt': createdAt.toUtc().toIso8601String(),
    if (localOrder > 0) 'localOrder': localOrder,
  };
}
