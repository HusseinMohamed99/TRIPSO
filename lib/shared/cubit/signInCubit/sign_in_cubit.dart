import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tripso/shared/cubit/signInCubit/sign_in_state.dart';

/// Riverpod replacement for the old `SignInCubit`.
///
/// States, method names and behavior are preserved, including the mutable
/// [suffix]/[isPassword] password-visibility fields the screen reads after
/// each [ShowPasswordState] emission.
class SignInNotifier extends Notifier<SignInStates> {
  @override
  SignInStates build() => SignInInitialState();

  ///START : SignIn With E-mail & Password
  Future<void> userSignIn({
    required String email,
    required String password,
  }) async {
    state = SignInLoadingState();
    await FirebaseAuth.instance
        .signInWithEmailAndPassword(email: email, password: password)
        .then((value) {
          state = SignInSuccessState(value.user!.uid);
        })
        .catchError((error) {
          state = SignInErrorState(error.toString());
        });
  }

  ///END : SignIn With E-mail & Password

  ///START : Show Password
  IconData suffix = Icons.visibility_outlined;
  bool isPassword = true;
  void showPassword() {
    isPassword = !isPassword;
    suffix = isPassword
        ? Icons.visibility_outlined
        : Icons.visibility_off_outlined;

    state = ShowPasswordState();
  }

  ///END : Show Password
}

/// Auto-dispose preserves the old screen-scoped `BlocProvider` lifetime:
/// state resets when the sign-in screen leaves the tree.
final signInProvider =
    NotifierProvider.autoDispose<SignInNotifier, SignInStates>(
      SignInNotifier.new,
    );
