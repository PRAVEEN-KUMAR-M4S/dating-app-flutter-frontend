import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/date_field.dart';
import '../controller/auth_controller.dart';
import '../controller/session_controller.dart';
import 'widgets/auth_shell.dart';

/// Screen 2b: Complete signup when it stopped before the date of birth.
class CompleteSignupView extends StatefulWidget {
  const CompleteSignupView({super.key});

  @override
  State<CompleteSignupView> createState() => _CompleteSignupViewState();
}

class _CompleteSignupViewState extends State<CompleteSignupView> {
  late final AuthController _auth;
  late final SessionController _session;

  @override
  void initState() {
    super.initState();
    _auth = Get.find<AuthController>();
    _session = Get.find<SessionController>();
    // Reset after the first frame so the previous screen is not rebuilt
    // during this route's build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _auth.startCompleteSignup();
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

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      center: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const BrandHeader(compact: true),
          const SizedBox(height: 24),
          Text(
            'Finish your signup',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Add your date of birth to confirm you are 18+. '
            'Your account is already saved.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          AuthCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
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
                    label: 'Continue',
                    loading: _auth.submitting.value,
                    onPressed: _auth.submitCompleteSignup,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: _session.signOut,
              child: const Text('Use another account'),
            ),
          ),
        ],
      ),
    );
  }
}
