import 'package:flutter/material.dart';

import '../view_models/auth_view_model.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.viewModel});
  final AuthViewModel viewModel;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _registration = false;
  bool _visible = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final success = await widget.viewModel.submit(
      email: _email.text,
      password: _password.text,
      registration: _registration,
      confirmation: _confirmation.text,
    );
    if (success && mounted) {
      _password.clear();
      _confirmation.clear();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_registration ? 'Регистрация' : 'Вход')),
    body: ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, child) {
        final model = widget.viewModel;
        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _form,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      key: const Key('auth_email'),
                      controller: _email,
                      enabled: !model.busy,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) =>
                          RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                              .hasMatch(value?.trim() ?? '')
                          ? null
                          : 'Введите корректный email',
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const Key('auth_password'),
                      controller: _password,
                      enabled: !model.busy,
                      obscureText: !_visible,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: 'Пароль',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          tooltip: _visible
                              ? 'Скрыть пароль'
                              : 'Показать пароль',
                          onPressed: () => setState(() => _visible = !_visible),
                          icon: Icon(
                            _visible ? Icons.visibility_off : Icons.visibility,
                          ),
                        ),
                      ),
                      validator: (value) => value == null || value.isEmpty
                          ? 'Введите пароль'
                          : _registration && value.length < 6
                          ? 'Минимум 6 символов'
                          : null,
                    ),
                    if (_registration) ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        key: const Key('auth_confirmation'),
                        controller: _confirmation,
                        enabled: !model.busy,
                        obscureText: !_visible,
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: const InputDecoration(
                          labelText: 'Подтвердите пароль',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) => value == null || value.isEmpty
                            ? 'Повторите пароль'
                            : value != _password.text
                            ? 'Пароли не совпадают'
                            : null,
                      ),
                    ],
                    if (model.error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Text(model.error!),
                      ),
                    const SizedBox(height: 16),
                    if (model.busy) const LinearProgressIndicator(),
                    FilledButton(
                      onPressed: model.busy ? null : _submit,
                      child: Text(
                        _registration ? 'Зарегистрироваться' : 'Войти',
                      ),
                    ),
                    TextButton(
                      onPressed: model.busy
                          ? null
                          : () {
                              setState(() {
                                _registration = !_registration;
                                _password.clear();
                                _confirmation.clear();
                                _form.currentState?.reset();
                              });
                              model.clearError();
                            },
                      child: Text(
                        _registration
                            ? 'Уже есть аккаунт? Войти'
                            : 'Создать аккаунт',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}
