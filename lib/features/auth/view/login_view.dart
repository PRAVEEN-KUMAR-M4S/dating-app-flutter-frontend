import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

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

  @override
  void initState() {
    super.initState();
    _auth = Get.find<AuthController>();
    // Reset after the first frame so the previous screen is not rebuilt
    // during this route's build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _auth.startLogin();
    });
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Obx(
                  () => AppTextField(
                    controller: _auth.emailController,
                    label: 'Email',
                    hint: 'you@example.com',
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    errorText: _auth.fieldErrors['email'],
                    autofillHints: const <String>[AutofillHints.email],
                  ),
                ),
                const SizedBox(height: 16),
                Obx(
                  () => AppTextField(
                    controller: _auth.passwordController,
                    label: 'Password',
                    hint: 'Enter your password',
                    obscure: true,
                    textInputAction: TextInputAction.done,
                    errorText: _auth.fieldErrors['password'],
                    autofillHints: const <String>[AutofillHints.password],
                    onSubmitted: (_) => _auth.submitLogin(),
                  ),
                ),
                Obx(() => FormErrorText(message: _auth.formError.value)),
                const SizedBox(height: 20),
                Obx(
                  () => AppButton(
                    label: 'Log in',
                    loading: _auth.submitting.value,
                    onPressed: _auth.submitLogin,
                  ),
                ),
              ],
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
                onPressed: () => Get.toNamed(Routes.register),
                child: const Text('Create an account'),
              ),
            ],
          ),
          if (kDebugMode)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Test accounts: arjun@example.com or priya@example.com\n'
                'Password: password123',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11.5,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
