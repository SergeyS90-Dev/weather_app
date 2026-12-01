import 'package:flutter/material.dart';

import '../models/auth_user.dart';
import '../services/open_meteo_weather_service.dart';
import '../services/post_storage.dart';
import '../services/profile_photo_picker.dart';
import '../services/profile_storage.dart';
import '../services/shared_preferences_post_storage.dart';
import '../services/shared_preferences_profile_storage.dart';
import '../services/weather_service.dart';
import '../view_models/auth_view_model.dart';
import '../view_models/posts_view_model.dart';
import '../view_models/profile_view_model.dart';
import '../view_models/weather_view_model.dart';
import 'create_post_dialog.dart';
import 'feed_screen.dart';
import 'profile_screen.dart';
import 'weather_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({
    super.key,
    required this.user,
    required this.authViewModel,
    this.weatherService,
    this.profileStorage,
    this.photoPicker,
    this.postStorage,
  });
  final AuthUser user;
  final AuthViewModel authViewModel;
  final WeatherService? weatherService;
  final ProfileStorage? profileStorage;
  final ProfilePhotoPicker? photoPicker;
  final PostStorage? postStorage;

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  late final WeatherViewModel _weatherViewModel;
  late final ProfileViewModel _profileViewModel;
  late final PostsViewModel _postsViewModel;
  final _profileScrollController = ScrollController();
  static const _titles = ['Погода', 'Лента', 'Профиль'];

  @override
  void initState() {
    super.initState();
    _weatherViewModel = WeatherViewModel(
      widget.weatherService ?? OpenMeteoWeatherService(),
    );
    _weatherViewModel.loadWeather();
    _profileViewModel = ProfileViewModel(
      widget.profileStorage ??
          SharedPreferencesProfileStorage(uid: widget.user.uid),
      photoPicker: widget.photoPicker,
    );
    _profileViewModel.loadProfile();
    _postsViewModel = PostsViewModel(
      widget.postStorage ?? SharedPreferencesPostStorage(uid: widget.user.uid),
      uid: widget.user.uid,
    );
    _postsViewModel.loadPosts();
  }

  @override
  void dispose() {
    _weatherViewModel.dispose();
    _profileViewModel.dispose();
    _postsViewModel.dispose();
    _profileScrollController.dispose();
    super.dispose();
  }

  void _showOwnProfile() {
    setState(() => _selectedIndex = 2);
    if (_profileScrollController.hasClients) _profileScrollController.jumpTo(0);
  }

  Future<void> _shareWeather() async {
    final weather = _weatherViewModel.weather;
    if (weather == null || _weatherViewModel.isLoading) return;
    _postsViewModel.clearSaveError();
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CreatePostDialog(
        weather: weather,
        author: _profileViewModel.profile,
        viewModel: _postsViewModel,
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Запись сохранена локально')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_titles[_selectedIndex])),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          ListenableBuilder(
            listenable: _profileViewModel,
            builder: (context, child) => WeatherScreen(
              viewModel: _weatherViewModel,
              onShare:
                  _profileViewModel.isBusy ||
                      _profileViewModel.loadError != null
                  ? null
                  : _shareWeather,
            ),
          ),
          FeedScreen(
            postsViewModel: _postsViewModel,
            onOwnAuthorTap: _showOwnProfile,
          ),
          ProfileScreen(
            viewModel: _profileViewModel,
            onWeatherTap: () => setState(() => _selectedIndex = 0),
            authViewModel: widget.authViewModel,
            postsViewModel: _postsViewModel,
            onOwnAuthorTap: _showOwnProfile,
            scrollController: _profileScrollController,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.cloud_outlined),
            selectedIcon: Icon(Icons.cloud),
            label: 'Погода',
          ),
          NavigationDestination(
            icon: Icon(Icons.feed_outlined),
            selectedIcon: Icon(Icons.feed),
            label: 'Лента',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Профиль',
          ),
        ],
      ),
    );
  }
}
