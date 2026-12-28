import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/validators/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/date_field.dart';
import '../../../routes/app_routes.dart';
import '../controller/auth_controller.dart';
import 'widgets/auth_shell.dart';

/// Screen 2: Register with email, password and date of birth (18+).
class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  late final AuthController _auth;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _auth = Get.find<AuthController>();
    // Reset after the first frame so the previous screen is not rebuilt
    // during this route's build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _auth.resetForm();
    });
  }

  Future<void> _pickDateOfBirth() async {
    final DateTime now = DateTime.now();
    final DateTime initial =
        _auth.dateOfBirth ?? DateTime(now.year - 25, now.month, now.day);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 100, now.month, now.day),
      lastDate: now,
      helpText: 'Select your date of birth',
    );
    if (picked != null) _auth.setDateOfBirth(picked);
  }

  void _submit() {
    if (_auth.submitting.value) return;
    final bool valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;
    _auth.submitRegister();
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => Get.offNamed(Routes.login),
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: const Text('Back to login'),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Create account',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 6),
          Text(
            'Join a warm, respectful community.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          AuthCard(
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  AppTextField(
                    controller: _auth.emailController,
                    label: 'Email',
                    hint: 'Enter your email',
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const <String>[AutofillHints.email],
                    validator: Validators.email,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _auth.passwordController,
                    label: 'Password',
                    hint: 'At least 8 characters',
                    obscure: true,
                    textInputAction: TextInputAction.next,
                    autofillHints: const <String>[AutofillHints.newPassword],
                    validator: Validators.registerPassword,
                  ),
                  const SizedBox(height: 16),
                  Obx(
                    () => DateField(
                      label: 'Date of birth',
                      badgeText: '18+ only',
                      value: _auth.dobController.text,
                      errorText: _auth.fieldErrors['dateOfBirth'],
                      onTap: _pickDateOfBirth,
                    ),
                  ),
                  Obx(() => FormErrorText(message: _auth.formError.value)),
                  const SizedBox(height: 20),
                  Obx(
                    () => AppButton(
                      label: 'Register',
                      loading: _auth.submitting.value,
                      onPressed: _submit,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
