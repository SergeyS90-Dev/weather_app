import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/user_profile.dart';
import '../models/weather.dart';
import '../models/weather_post.dart';
import '../services/post_storage.dart';

String _newPostId() {
  final random = Random.secure();
  return List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

class PostsViewModel extends ChangeNotifier {
  PostsViewModel(
    this._storage, {
    this.uid = localAuthorId,
    DateTime Function()? now,
    String Function()? newId,
  }) : _now = now ?? DateTime.now,
       _newId = newId ?? _newPostId;
  final PostStorage _storage;
  final String uid;
  final DateTime Function() _now;
  final String Function() _newId;
  List<WeatherPost> _posts = [];
  bool _isLoading = false;
  bool _isSaving = false;
  bool _loaded = false;
  bool _disposed = false;
  String? _loadError;
  String? _saveError;
  List<WeatherPost> get posts => List.unmodifiable(_posts);
  bool get isLoading => _isLoading;
  bool get hasLoaded => _loaded;
  bool get isSaving => _isSaving;
  bool get canCreate => _loaded && !_isLoading && !_isSaving && !_disposed;
  String? get loadError => _loadError;
  String? get saveError => _saveError;

  void _sort(List<WeatherPost> posts) {
    final order = {for (var i = 0; i < posts.length; i++) posts[i].id: i};
    posts.sort((a, b) {
      final byTime = b.createdAt.compareTo(a.createdAt);
      if (byTime != 0) return byTime;
      final byOrder = b.localOrder.compareTo(a.localOrder);
      if (byOrder != 0) return byOrder;
      if (a.localOrder > 0) return a.id.compareTo(b.id);
      return order[a.id]!.compareTo(order[b.id]!);
    });
  }

  Future<void> loadPosts() async {
    if (_disposed || _isLoading || _isSaving) return;
    _isLoading = true;
    _loadError = null;
    notifyListeners();
    try {
      final posts = await _storage.load();
      if (posts.any((post) => !post.isOwn(uid))) {
        throw StateError('Чужие записи');
      }
      _sort(posts);
      if (!_disposed) {
        _posts = posts;
        _loaded = true;
      }
    } catch (_) {
      if (!_disposed) {
        _loaded = false;
        _loadError = 'Не удалось восстановить записи. Повторите загрузку перед созданием новой записи.';
      }
    } finally {
      if (!_disposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  void clearSaveError() {
    if (_disposed) return;
    _saveError = null;
    notifyListeners();
  }

  Future<bool> createPost({
    required Weather? weather,
    required UserProfile author,
    required String comment,
  }) async {
    if (!canCreate) return false;
    if (weather == null || comment.trim().isEmpty) {
      _saveError = weather == null
          ? 'Сначала загрузите погоду.'
          : 'Введите комментарий.';
      notifyListeners();
      return false;
    }
    _isSaving = true;
    _saveError = null;
    notifyListeners();
    try {
      final id = _newId();
      if (id.isEmpty || _posts.any((post) => post.id == id)) {
        throw StateError('Повтор ID');
      }
      final post = WeatherPost(
        id: id,
        author: PostAuthor.local(author, uid: uid),
        weather: Weather.fromJson(weather.toJson()),
        city: weather.city,
        comment: comment.trim(),
        createdAt: _now().toUtc(),
        localOrder: _posts.length + 1,
      );
      final candidate = [post, ..._posts];
      _sort(candidate);
      await _storage.addPost(post);
      if (_disposed) return false;
      _posts = candidate;
      return true;
    } catch (_) {
      if (!_disposed) {
        _saveError = 'Не удалось сохранить запись. Комментарий сохранён в форме; попробуйте ещё раз.';
      }
      return false;
    } finally {
      if (!_disposed) {
        _isSaving = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
