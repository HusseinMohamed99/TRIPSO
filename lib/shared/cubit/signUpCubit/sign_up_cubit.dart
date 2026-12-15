import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tripso/model/user_model.dart';
import 'package:tripso/shared/cubit/signUpCubit/sign_up_state.dart';

/// Riverpod replacement for the old `SignUpCubit`.
///
/// States, method names and behavior are preserved, including the mutable
/// [suffix]/[isPassword] password-visibility fields the screen reads after
/// each [ChangePasswordSignUpState] emission.
class SignUpNotifier extends Notifier<SignUpStates> {
  @override
  SignUpStates build() => SignUpInitialState();

  void userSignUp({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String phone,
  }) async {
    state = SignUpLoadingState();
    FirebaseAuth.instance
        .createUserWithEmailAndPassword(email: email, password: password)
        .then((value) {
          userCreate(
            phone: phone,
            email: email,
            firstName: firstName,
            lastName: lastName,
            uId: value.user!.uid,
          );
        })
        .catchError((error) {
          state = SignUpErrorState(error.toString());
        });
  }

  void userCreate({
    required String email,
    required String firstName,
    required String lastName,
    required String uId,
    required String phone,
  }) async {
    UserModel model = UserModel(
      email: email,
      firstName: firstName,
      lastName: lastName,
      uId: uId,
      image:
          'https://cdn-icons-png.flaticon.com/512/214/214070.png?w=740&t=st=1676604521~exp=1676605121~hmac=cbd7577a96e66bf8093132e5b5da0c2a649f4f7c7cdfb6019708db0b417ddc8c',
      phone: phone,
    );
    FirebaseFirestore.instance
        .collection('users')
        .doc(uId)
        .set(model.toFireStore())
        .then((value) {
          state = UserCreateSuccessState(uId);
        })
        .catchError((error) {
          state = UserCreateErrorState(error.toString());
        });
  }

  IconData suffix = Icons.visibility_outlined;
  bool isPassword = true;

  void showPassword() {
    isPassword = !isPassword;
    suffix = isPassword
        ? Icons.visibility_outlined
        : Icons.visibility_off_outlined;

    state = ChangePasswordSignUpState();
  }
}

/// Auto-dispose preserves the old screen-scoped `BlocProvider` lifetime:
/// state resets when the sign-up screen leaves the tree.
final signUpProvider =
    NotifierProvider.autoDispose<SignUpNotifier, SignUpStates>(
      SignUpNotifier.new,
    );
