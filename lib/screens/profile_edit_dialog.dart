import 'package:flutter/material.dart';

import '../view_models/profile_view_model.dart';

class ProfileEditDialog extends StatefulWidget {
  const ProfileEditDialog({super.key, required this.viewModel});
  final ProfileViewModel viewModel;

  @override
  State<ProfileEditDialog> createState() => _ProfileEditDialogState();
}

class _ProfileEditDialogState extends State<ProfileEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _city;
  late final TextEditingController _about;

  @override
  void initState() {
    super.initState();
    final profile = widget.viewModel.profile;
    _name = TextEditingController(text: profile.name);
    _city = TextEditingController(text: profile.city);
    _about = TextEditingController(text: profile.about);
  }

  @override
  void dispose() {
    _name.dispose();
    _city.dispose();
    _about.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final saved = await widget.viewModel.saveProfile(
      name: _name.text,
      city: _city.text,
      about: _about.text,
    );
    if (saved && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, child) {
        final saving = widget.viewModel.isSaving;
        return PopScope(
          canPop: !saving,
          child: AlertDialog(
            scrollable: true,
            title: Text(
              widget.viewModel.profile.isComplete
                  ? 'Редактировать профиль'
                  : 'Заполнить профиль',
            ),
            content: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      key: const Key('profile_name'),
                      controller: _name,
                      enabled: !saving,
                      decoration: const InputDecoration(labelText: 'Имя'),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Введите имя'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const Key('profile_city'),
                      controller: _city,
                      enabled: !saving,
                      decoration: const InputDecoration(labelText: 'Город'),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Введите город'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const Key('profile_about'),
                      controller: _about,
                      enabled: !saving,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(labelText: 'О себе'),
                    ),
                    if (widget.viewModel.saveError != null) ...[
                      const SizedBox(height: 16),
                      Text(widget.viewModel.saveError!),
                    ],
                    if (saving) const LinearProgressIndicator(),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.of(context).pop(),
                child: const Text('Отмена'),
              ),
              FilledButton(
                onPressed: saving ? null : _save,
                child: const Text('Сохранить'),
              ),
            ],
          ),
        );
      },
    );
  }
}
