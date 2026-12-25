import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/validators/validators.dart';
import '../../../routes/app_routes.dart';
import '../../home/controller/home_controller.dart';
import '../model/private_user_model.dart';
import '../repository/auth_repository.dart';
import 'session_controller.dart';

/// Controller for the auth flow: login, register and complete signup.
class AuthController extends GetxController {
  AuthController(this._authRepository, this._session);

  final AuthRepository _authRepository;
  final SessionController _session;

  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController dobController = TextEditingController();

  final RxMap<String, String> fieldErrors = <String, String>{}.obs;
  final RxBool submitting = false.obs;
  final RxString formError = ''.obs;

  DateTime? _dateOfBirth;

  DateTime? get dateOfBirth => _dateOfBirth;

  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();
    dobController.dispose();
    super.onClose();
  }

  // ------------------------------------------------------------ screen setup

  void startLogin() => _resetForm();

  void startRegister() => _resetForm();

  void startCompleteSignup() => _resetForm();

  void _resetForm() {
    emailController.clear();
    passwordController.clear();
    dobController.clear();
    _dateOfBirth = null;
    fieldErrors.clear();
    formError.value = '';
    submitting.value = false;
  }

  void setDateOfBirth(DateTime? date) {
    _dateOfBirth = date;
    dobController.text = date == null ? '' : DateFormatter.shortDate(date);
    if (date != null) fieldErrors.remove('dateOfBirth');
  }

  // ------------------------------------------------------------------ login

  Future<void> submitLogin() async {
    if (submitting.value) return;
    final Map<String, String> errors = <String, String>{};
    _check(errors, 'email', Validators.email(emailController.text));
    _check(
      errors,
      'password',
      Validators.loginPassword(passwordController.text),
    );
    _applyErrors(errors);
    if (errors.isNotEmpty) return;

    formError.value = '';
    submitting.value = true;
    try {
      final PrivateUserModel user = await _authRepository.login(
        email: emailController.text.trim(),
        password: passwordController.text,
      );
      await _session.signIn(user);
      _routeAfterSignIn(user, afterSignup: false);
    } on AppException catch (e) {
      formError.value = e.message;
    } catch (_) {
      formError.value = ErrorMessages.unexpected;
    } finally {
      submitting.value = false;
    }
  }

  // --------------------------------------------------------------- register

  Future<void> submitRegister() async {
    if (submitting.value) return;
    final Map<String, String> errors = <String, String>{};
    _check(errors, 'email', Validators.email(emailController.text));
    _check(
      errors,
      'password',
      Validators.registerPassword(passwordController.text),
    );
    _check(errors, 'dateOfBirth', Validators.dateOfBirth(_dateOfBirth));
    _applyErrors(errors);
    if (errors.isNotEmpty) return;

    formError.value = '';
    submitting.value = true;
    try {
      final PrivateUserModel user = await _authRepository.register(
        email: emailController.text.trim(),
        password: passwordController.text,
        dateOfBirth: _dateOfBirth!,
      );
      await _session.signIn(user);
      _routeAfterSignIn(user, afterSignup: true);
    } on AppException catch (e) {
      formError.value = e.message;
    } catch (_) {
      formError.value = ErrorMessages.unexpected;
    } finally {
      submitting.value = false;
    }
  }

  // --------------------------------------------------------- complete signup

  Future<void> submitCompleteSignup() async {
    if (submitting.value) return;
    final Map<String, String> errors = <String, String>{};
    _check(errors, 'dateOfBirth', Validators.dateOfBirth(_dateOfBirth));
    _applyErrors(errors);
    if (errors.isNotEmpty) return;

    final PrivateUserModel? current = _session.user.value;
    if (current == null) {
      formError.value = ErrorMessages.sessionExpired;
      return;
    }

    formError.value = '';
    submitting.value = true;
    try {
      final PrivateUserModel updated = await _authRepository.saveDateOfBirth(
        userId: current.id,
        dateOfBirth: _dateOfBirth!,
      );
      await _session.signIn(updated);
      _routeAfterSignIn(updated, afterSignup: true);
    } on AppException catch (e) {
      formError.value = e.message;
    } catch (_) {
      formError.value = ErrorMessages.unexpected;
    } finally {
      submitting.value = false;
    }
  }

  // ----------------------------------------------------------------- helpers

  void _check(Map<String, String> errors, String key, String? message) {
    if (message != null) errors[key] = message;
  }

  void _applyErrors(Map<String, String> errors) {
    fieldErrors.clear();
    fieldErrors.addAll(errors);
  }

  void _routeAfterSignIn(
    PrivateUserModel user, {
    required bool afterSignup,
  }) {
    if (user.needsDateOfBirth) {
      Get.offAllNamed(Routes.completeSignup);
      return;
    }
    if (afterSignup) {
      Get.offAllNamed(Routes.homeTab(HomeTabs.profile));
    } else {
      Get.offAllNamed(Routes.home);
    }
  }
}
