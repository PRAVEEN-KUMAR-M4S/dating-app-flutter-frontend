import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/validators/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../routes/app_routes.dart';
import '../controller/auth_controller.dart';
import 'widgets/auth_shell.dart';

/// Screen 1: Login.
class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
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

  void _submit() {
    if (_auth.submitting.value) return;
    final bool valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;
    _auth.submitLogin();
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      center: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const BrandHeader(),
          const SizedBox(height: 28),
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
                    hint: 'Enter your password',
                    obscure: true,
                    textInputAction: TextInputAction.done,
                    autofillHints: const <String>[AutofillHints.password],
                    validator: Validators.loginPassword,
                    onSubmitted: (_) => _submit(),
                  ),
                  Obx(() => FormErrorText(message: _auth.formError.value)),
                  const SizedBox(height: 20),
                  Obx(
                    () => AppButton(
                      label: 'Log in',
                      loading: _auth.submitting.value,
                      onPressed: _submit,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text(
                'New to Kindred?',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              TextButton(
                onPressed: () => Get.offNamed(Routes.register),
                child: const Text('Create an account'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
