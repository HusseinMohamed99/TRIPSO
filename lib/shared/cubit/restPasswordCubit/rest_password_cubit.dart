import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tripso/shared/cubit/restPasswordCubit/rest_password_state.dart';

/// Riverpod replacement for the old `ResetPasswordCubit`.
///
/// States, method name and behavior are preserved.
class ResetPasswordNotifier extends Notifier<ResetPasswordStates> {
  @override
  ResetPasswordStates build() => ResetPasswordInitialState();

  void resetPassword({required String email}) {
    state = ResetPasswordLoadingState();

    FirebaseAuth.instance
        .sendPasswordResetEmail(email: email)
        .then((value) {
          state = ResetPasswordSuccessState();
        })
        .catchError((error) {
          debugPrint(error.toString());
          state = ResetPasswordErrorState();
        });
  }
}

/// Auto-dispose preserves the old screen-scoped `BlocProvider` lifetime:
/// state resets when the forgot-password screen leaves the tree.
final resetPasswordProvider =
    NotifierProvider.autoDispose<ResetPasswordNotifier, ResetPasswordStates>(
      ResetPasswordNotifier.new,
    );
