import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/mobile/screens/plans/shared_plans_screen.dart';
import 'package:tripso/model/shared_plan_model.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/styles/theme.dart';

import 'support/widget_fonts.dart';

SharedPlan samplePlan() {
  return const SharedPlan(
    id: 'plan1',
    title: 'Cairo weekend',
    ownerUid: 'owner1',
    ownerEmail: 'owner@example.com',
    members: {
      'owner1': SharedPlanRole.owner,
      'editor1': SharedPlanRole.editor,
      'viewer1': SharedPlanRole.viewer,
    },
    memberEmails: {
      'owner1': 'owner@example.com',
      'editor1': 'editor@example.com',
      'viewer1': 'viewer@example.com',
    },
    invites: {'pending@example.com': SharedPlanRole.editor},
    stops: [
      SharedPlanStop(id: 's1', title: 'Citadel', dayIndex: 1, note: 'Morning'),
      SharedPlanStop(id: 's2', title: 'Khan el-Khalili', dayIndex: 2),
    ],
    createdAtMs: 1000,
    updatedAtMs: 2000,
  );
}

void main() {
  setUpWidgetFonts();

  group('SharedPlan model', () {
    test('roles gate editing and membership management', () {
      final plan = samplePlan();
      expect(plan.roleFor('owner1'), SharedPlanRole.owner);
      expect(plan.canEdit('owner1'), isTrue);
      expect(plan.canEdit('editor1'), isTrue);
      expect(plan.canEdit('viewer1'), isFalse);
      expect(plan.canEdit('stranger'), isFalse);
      expect(plan.canEdit(null), isFalse);
      expect(plan.canManageMembers('owner1'), isTrue);
      expect(plan.canManageMembers('editor1'), isFalse);
      expect(plan.isOwner('viewer1'), isFalse);
    });

    test('firestore round trip keeps members, invites and stops', () {
      final plan = samplePlan();
      final data = plan.toFirestore();
      // Denormalized arrays mirror their maps for arrayContains queries.
      expect((data['memberUids'] as List).toSet(), {
        'owner1',
        'editor1',
        'viewer1',
      });
      expect(data['invitedEmailList'], ['pending@example.com']);
      expect((data['members'] as Map)['editor1'], 'editor');

      final restored = SharedPlan.fromFirestore(plan.id, data);
      expect(restored.title, plan.title);
      expect(restored.members, plan.members);
      expect(restored.invites, plan.invites);
      expect(restored.stops.map((s) => s.title), [
        'Citadel',
        'Khan el-Khalili',
      ]);
      expect(restored.stopsForDay(2).single.title, 'Khan el-Khalili');
      expect(restored.days, [1, 2]);
    });

    test('fromFirestore tolerates missing and malformed fields', () {
      final plan = SharedPlan.fromFirestore('x', {
        'title': '  Trip  ',
        'members': {'a': 'owner', 'b': 'superuser', '': 'editor'},
        'stops': [
          {'id': 's', 'title': 'Museum', 'dayIndex': 0},
          {'id': 'bad', 'title': '   '},
          'not-a-map',
        ],
      });
      expect(plan.title, 'Trip');
      expect(plan.members, {'a': SharedPlanRole.owner});
      expect(plan.stops.single.dayIndex, 1);
      expect(plan.inviteRoleFor('nobody@example.com'), isNull);
    });

    test('invite identifier classification: email, uid, invalid', () {
      expect(classifyInviteIdentifier(' Friend@Example.com '), (
        kind: InviteKind.email,
        value: 'friend@example.com',
      ));
      expect(classifyInviteIdentifier('abc123UID'), (
        kind: InviteKind.uid,
        value: 'abc123UID',
      ));
      expect(
        classifyInviteIdentifier('not-an-email@').kind,
        InviteKind.invalid,
      );
      expect(classifyInviteIdentifier('has space').kind, InviteKind.invalid);
      expect(classifyInviteIdentifier('  ').kind, InviteKind.invalid);
      expect(isValidEmail('a@b.co'), isTrue);
      expect(isValidEmail('a@b'), isFalse);
    });

    test('pending invite role lookup is case-insensitive', () {
      expect(
        samplePlan().inviteRoleFor(' Pending@Example.COM '),
        SharedPlanRole.editor,
      );
    });
  });

  group('firestore.rules sharedPlans guard (static, not an emulator test)', () {
    final rules = File('firestore.rules').readAsStringSync();

    test('member-only read, owner/editor write, owner-only delete', () {
      expect(rules, contains('match /sharedPlans/{planId}'));
      expect(rules, contains('allow read: if isSharedMember(resource.data)'));
      expect(rules, contains('canEditSharedPlan(resource.data)'));
      expect(rules, contains('allow delete: if isSharedOwner(resource.data)'));
      // Editors are limited to content fields.
      expect(
        rules,
        contains("hasOnly(['title', 'cityId', 'stops', 'updatedAt']"),
      );
      // Invitee claim is bound to the invited role.
      expect(rules, contains('== resource.data.invites[authEmail()]'));
      // Existing collections keep their rules.
      expect(rules, contains('match /customizePlan/{uId}/{document=**}'));
      expect(rules, contains('match /cities/{cId}'));
    });
  });

  group('SharedPlanDetailView role behaviour', () {
    Future<void> pump(
      WidgetTester tester,
      String currentUid, {
      Locale locale = const Locale('en'),
    }) async {
      tester.view.physicalSize = const Size(360, 690);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 690),
          builder: (context, _) => MaterialApp(
            locale: locale,
            supportedLocales: supportedLocales,
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: ThemeApp.lightTheme,
            home: Scaffold(
              body: SharedPlanDetailView(
                plan: samplePlan(),
                currentUid: currentUid,
                onAddStop: (_) async {},
                onEditStop: (_) async {},
                onDeleteStop: (_) async {},
                onInvite: (_, _) async {},
                onChangeRole: (_, _) async {},
                onRemoveMember: (_) async {},
                onRevokeInvite: (_) async {},
                onLeave: () async {},
                onDelete: () async {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('viewer is read-only: banner, no edit controls', (
      tester,
    ) async {
      await pump(tester, 'viewer1');
      expect(find.text('Citadel'), findsOneWidget);
      expect(
        find.text('You are a viewer — this plan is read-only.'),
        findsOneWidget,
      );
      expect(find.text('Viewer'), findsWidgets);
      expect(find.text('Add stop'), findsNothing);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
      expect(find.byIcon(Icons.delete_outline), findsNothing);
      expect(find.text('Invite a companion'), findsNothing);
      expect(find.text('Delete plan'), findsNothing);
    });

    testWidgets('editor can edit stops but cannot manage members', (
      tester,
    ) async {
      await pump(tester, 'editor1');
      expect(find.text('Editor'), findsWidgets);
      expect(find.text('Add stop'), findsOneWidget);
      expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
      expect(find.text('Invite a companion'), findsNothing);
      expect(find.text('Delete plan'), findsNothing);
    });

    testWidgets('owner sees invite form, pending invites and delete', (
      tester,
    ) async {
      await pump(tester, 'owner1');
      expect(find.text('Owner'), findsWidgets);
      expect(find.text('Add stop'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Invite a companion'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('pending@example.com'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Invite'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Invite'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Delete plan'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Delete plan'), findsOneWidget);
    });

    testWidgets('arabic strings render for shared plans', (tester) async {
      await pump(tester, 'viewer1', locale: const Locale('ar'));
      expect(find.text('أنت مشاهد — الخطة دي للقراءة بس.'), findsOneWidget);
      expect(find.text('المحطات'), findsOneWidget);
    });
  });
}
