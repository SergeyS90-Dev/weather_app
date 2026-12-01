import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/profile_photo.dart';
import '../models/user_profile.dart';
import '../services/image_picker_photo_picker.dart';
import '../services/profile_photo_picker.dart';
import '../services/profile_photo_validator.dart';
import '../services/profile_storage.dart';

class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel(this._storage, {ProfilePhotoPicker? photoPicker})
    : _photoPicker = photoPicker ?? ImagePickerPhotoPicker();

  final ProfileStorage _storage;
  final ProfilePhotoPicker _photoPicker;
  final _photoValidator = ProfilePhotoValidator();
  UserProfile _profile = const UserProfile.empty();
  Uint8List? _photoBytes;
  bool _isLoading = false;
  bool _isSaving = false;
  bool _isChangingPhoto = false;
  bool _disposed = false;
  String? _loadError;
  String? _saveError;
  String? _photoError;

  UserProfile get profile => _profile;
  Uint8List? get photoBytes => _photoBytes;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isChangingPhoto => _isChangingPhoto;
  bool get isBusy => _isLoading || _isSaving || _isChangingPhoto;
  String? get loadError => _loadError;
  String? get saveError => _saveError;
  String? get photoError => _photoError;

  Future<void> loadProfile() async {
    if (_disposed || isBusy) return;
    _isLoading = true;
    _loadError = null;
    _photoError = null;
    notifyListeners();
    try {
      var result = await _storage.load() ?? const UserProfile.empty();
      Uint8List? bytes;
      final photo = result.photoBase64;
      if (photo != null) {
        try {
          bytes = decodeProfilePhoto(photo);
          await _photoValidator.validate(bytes);
        } on ProfilePhotoException {
          result = result.withPhoto(null);
          bytes = null;
          if (!_disposed) {
            _photoError = 'Сохранённое фото повреждено или слишком большое. Данные профиля восстановлены; выберите другое фото.';
          }
        }
      }
      if (!_disposed) {
        _profile = result;
        _photoBytes = bytes;
      }
    } catch (_) {
      if (!_disposed) {
        _loadError = 'Не удалось восстановить профиль. Можно повторить загрузку или заполнить его заново.';
      }
    } finally {
      if (!_disposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  void clearSaveError() {
    if (_disposed || _saveError == null) return;
    _saveError = null;
    notifyListeners();
  }

  Future<bool> saveProfile({
    required String name,
    required String city,
    required String about,
  }) async {
    if (_disposed || isBusy) return false;
    if (name.trim().isEmpty || city.trim().isEmpty) {
      _saveError = 'Заполните имя и город.';
      notifyListeners();
      return false;
    }
    final candidate = UserProfile(
      name: name.trim(),
      city: city.trim(),
      about: about.trim(),
      photoBase64: _profile.photoBase64,
    );
    _isSaving = true;
    _saveError = null;
    notifyListeners();
    try {
      await _storage.save(candidate);
      if (_disposed) return false;
      _profile = candidate;
      _loadError = null;
      return true;
    } catch (_) {
      if (!_disposed) {
        _saveError = 'Не удалось сохранить профиль. Попробуйте ещё раз.';
      }
      return false;
    } finally {
      if (!_disposed) {
        _isSaving = false;
        notifyListeners();
      }
    }
  }

  Future<void> choosePhoto() async {
    if (_disposed || isBusy) return;
    _isChangingPhoto = true;
    _photoError = null;
    notifyListeners();
    try {
      final selected = await _photoPicker.pickPhoto();
      if (selected == null || _disposed) return;
      final bytes = Uint8List.fromList(selected);
      await _photoValidator.validate(bytes);
      if (_disposed) return;
      await _savePhoto(base64Encode(bytes), bytes);
    } on ProfilePhotoException catch (error) {
      if (!_disposed) _photoError = error.message;
    } catch (_) {
      if (!_disposed) {
        _photoError = 'Не удалось выбрать или сохранить фото. Прежний профиль сохранён. Попробуйте ещё раз.';
      }
    } finally {
      if (!_disposed) {
        _isChangingPhoto = false;
        notifyListeners();
      }
    }
  }

  Future<void> removePhoto() async {
    if (_disposed || isBusy || _profile.photoBase64 == null) return;
    _isChangingPhoto = true;
    _photoError = null;
    notifyListeners();
    try {
      await _savePhoto(null, null);
    } catch (_) {
      if (!_disposed) {
        _photoError = 'Не удалось удалить фото. Прежний профиль сохранён. Попробуйте ещё раз.';
      }
    } finally {
      if (!_disposed) {
        _isChangingPhoto = false;
        notifyListeners();
      }
    }
  }

  Future<void> _savePhoto(String? encoded, Uint8List? bytes) async {
    final candidate = _profile.withPhoto(encoded);
    await _storage.save(candidate);
    if (!_disposed) {
      _profile = candidate;
      _photoBytes = bytes;
      _loadError = null;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
