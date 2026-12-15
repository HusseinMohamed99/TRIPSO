import 'package:flutter/material.dart';
import 'package:tripso/shared/widget/atlas_skeleton.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/mobile/screens/sign_in/sign_in_screen.dart';
import 'package:tripso/model/shared_plan_model.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/services/shared_plan_service.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';

/// Shared plans with companions: create a plan, invite by email/uid, and
/// follow plans shared with you. Roles: owner (manages members, deletes),
/// editor (edits stops), viewer (read-only). See docs/shared-plans.md.
class SharedPlansScreen extends StatefulWidget {
  const SharedPlansScreen({super.key, this.service});

  static const String routeName = 'SharedPlans';

  /// Injectable for tests; defaults to the live Firestore service.
  final SharedPlanService? service;

  @override
  State<SharedPlansScreen> createState() => _SharedPlansScreenState();
}

enum _SharedFilter { all, owned, withMe, invites }

class _SharedPlansScreenState extends State<SharedPlansScreen> {
  late final SharedPlanService _service = widget.service ?? SharedPlanService();
  _SharedFilter _filter = _SharedFilter.all;

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_errorText(error))));
    }
  }

  Future<void> _createPlan() async {
    final result = await showDialog<({String title, String firstStop})>(
      context: context,
      builder: (_) => const _CreateSharedPlanDialog(),
    );
    if (result == null || !mounted) return;
    await _run(() async {
      final stops = result.firstStop.trim().isEmpty
          ? const <SharedPlanStop>[]
          : [
              SharedPlanStop(
                id: 'stop-${DateTime.now().microsecondsSinceEpoch}',
                title: result.firstStop.trim(),
              ),
            ];
      final planId = await _service.createPlan(
        title: result.title,
        initialStops: stops,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              SharedPlanDetailScreen(planId: planId, service: _service),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final uid = _service.currentUid;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('shared_plans'))),
      floatingActionButton: uid == null
          ? null
          : FloatingActionButton.extended(
              onPressed: _createPlan,
              icon: const Icon(Icons.group_add_outlined),
              label: Text(context.tr('shared_create')),
            ),
      body: SafeArea(
        child: uid == null
            ? _SignedOutView(
                onSignIn: () =>
                    navigateTo(context, routeName: SignInScreen.routeName),
              )
            : StreamBuilder<List<SharedPlan>>(
                stream: _service.watchMyPlans(),
                builder: (context, plansSnapshot) {
                  return StreamBuilder<List<SharedPlan>>(
                    stream: _service.watchMyInvites(),
                    builder: (context, invitesSnapshot) {
                      if (plansSnapshot.hasError || invitesSnapshot.hasError) {
                        return _ErrorView(onRetry: () => setState(() {}));
                      }
                      if (!plansSnapshot.hasData || !invitesSnapshot.hasData) {
                        return const AtlasSkeletonList();
                      }
                      final plans = plansSnapshot.data!;
                      // A plan I already joined is not also a pending invite.
                      final memberIds = plans.map((plan) => plan.id).toSet();
                      final invites = invitesSnapshot.data!
                          .where((plan) => !memberIds.contains(plan.id))
                          .toList();
                      return _buildList(context, uid, plans, invites);
                    },
                  );
                },
              ),
      ),
    );
  }

  Widget _buildList(
    BuildContext context,
    String uid,
    List<SharedPlan> plans,
    List<SharedPlan> invites,
  ) {
    final visiblePlans = switch (_filter) {
      _SharedFilter.all => plans,
      _SharedFilter.owned => plans.where((plan) => plan.isOwner(uid)).toList(),
      _SharedFilter.withMe =>
        plans.where((plan) => !plan.isOwner(uid)).toList(),
      _SharedFilter.invites => const <SharedPlan>[],
    };
    final showInvites =
        _filter == _SharedFilter.all || _filter == _SharedFilter.invites;
    final isEmpty = visiblePlans.isEmpty && (!showInvites || invites.isEmpty);

    return ListView(
      padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 96.h),
      children: [
        Row(
          children: [
            const CompassMark(size: 44),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('shared_plans'),
                    style: GoogleFonts.dmSerifDisplay(
                      fontSize: 28.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    context.tr('shared_plans_subtitle'),
                    style: GoogleFonts.outfit(fontSize: 14.sp),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: 16.h),
        // One horizontally scrollable row of choices, never wrapping.
        SizedBox(
          height: 44.h,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _filterChip(
                _SharedFilter.all,
                Icons.people_alt_outlined,
                context.tr('shared_filter_all'),
              ),
              _filterChip(
                _SharedFilter.owned,
                Icons.workspace_premium_outlined,
                context.tr('shared_filter_owned'),
              ),
              _filterChip(
                _SharedFilter.withMe,
                Icons.group_outlined,
                context.tr('shared_filter_with_me'),
              ),
              _filterChip(
                _SharedFilter.invites,
                Icons.mail_outline,
                '${context.tr('shared_filter_invites')}'
                '${invites.isEmpty ? '' : ' (${invites.length})'}',
              ),
            ],
          ),
        ),
        SizedBox(height: 16.h),
        if (isEmpty)
          _EmptyView(
            filtered: _filter != _SharedFilter.all,
            onCreate: _createPlan,
          )
        else ...[
          if (showInvites)
            for (final invite in invites) ...[
              _InviteCard(
                plan: invite,
                onAccept: () => _run(() => _service.acceptInvite(invite)),
                onDecline: () => _run(() => _service.declineInvite(invite)),
              ),
              SizedBox(height: 16.h),
            ],
          for (final plan in visiblePlans) ...[
            _SharedPlanCard(
              plan: plan,
              currentUid: uid,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SharedPlanDetailScreen(
                      planId: plan.id,
                      service: _service,
                      initialPlan: plan,
                    ),
                  ),
                );
              },
            ),
            SizedBox(height: 16.h),
          ],
        ],
      ],
    );
  }

  Widget _filterChip(_SharedFilter filter, IconData icon, String label) {
    return Padding(
      padding: EdgeInsetsDirectional.only(end: 8.w),
      child: ChoiceChip(
        avatar: Icon(icon, size: 18.sp),
        label: Text(label),
        selected: _filter == filter,
        onSelected: (_) => setState(() => _filter = filter),
      ),
    );
  }
}

String _errorText(Object error) {
  if (error is StateError) return error.message;
  if (error is ArgumentError) return '${error.message}';
  return '$error';
}

IconData _roleIcon(SharedPlanRole role) => switch (role) {
  SharedPlanRole.owner => Icons.workspace_premium_outlined,
  SharedPlanRole.editor => Icons.edit_note_outlined,
  SharedPlanRole.viewer => Icons.visibility_outlined,
};

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.role});

  final SharedPlanRole role;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Chip(
      avatar: Icon(_roleIcon(role), size: 16.sp),
      label: Text(context.tr(role.labelKey)),
      visualDensity: VisualDensity.compact,
      side: BorderSide(color: theme.dividerColor),
    );
  }
}

class _SharedPlanCard extends StatelessWidget {
  const _SharedPlanCard({
    required this.plan,
    required this.currentUid,
    required this.onTap,
  });

  final SharedPlan plan;
  final String currentUid;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final role = plan.roleFor(currentUid);
    return InkWell(
      borderRadius: BorderRadius.circular(6).r,
      onTap: onTap,
      child: TicketCard(
        route: MonoData(
          '${plan.members.length} ${context.tr('shared_members')} · '
          '${plan.stops.length} ${context.tr('shared_stops')}',
        ),
        title: Row(
          children: [
            const Icon(Icons.people_alt_outlined),
            SizedBox(width: 8.w),
            Expanded(child: Text(plan.title)),
            const Icon(Icons.chevron_right),
          ],
        ),
        subtitle: Wrap(
          spacing: 8.w,
          runSpacing: 8.h,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (role != null) _RoleBadge(role: role),
            if (plan.ownerEmail.isNotEmpty) Text(plan.ownerEmail),
            if (plan.invites.isNotEmpty)
              Text(
                '${context.tr('shared_pending_invites')}: '
                '${plan.invites.length}',
              ),
          ],
        ),
      ),
    );
  }
}

class _InviteCard extends StatelessWidget {
  const _InviteCard({
    required this.plan,
    required this.onAccept,
    required this.onDecline,
  });

  final SharedPlan plan;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    return TicketCard(
      route: MonoData(context.tr('shared_filter_invites')),
      title: Row(
        children: [
          const Icon(Icons.mail_outline),
          SizedBox(width: 8.w),
          Expanded(child: Text(plan.title)),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${plan.ownerEmail.isEmpty ? context.tr('shared_role_owner') : plan.ownerEmail} '
            '${context.tr('shared_invited_you')}',
          ),
          SizedBox(height: 12.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: [
              FilledButton.icon(
                onPressed: onAccept,
                icon: const Icon(Icons.check),
                label: Text(context.tr('shared_accept')),
              ),
              OutlinedButton.icon(
                onPressed: onDecline,
                icon: const Icon(Icons.close),
                label: Text(context.tr('shared_decline')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.filtered, required this.onCreate});

  final bool filtered;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 48.h),
      child: Column(
        children: [
          const CompassMark(size: 100),
          SizedBox(height: 16.h),
          Text(
            filtered
                ? context.tr('shared_empty_filter')
                : context.tr('shared_empty_title'),
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 24.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (!filtered) ...[
            SizedBox(height: 8.h),
            Text(
              context.tr('shared_empty_body'),
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(fontSize: 14.sp),
            ),
            SizedBox(height: 24.h),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.group_add_outlined),
              label: Text(context.tr('shared_create')),
            ),
          ],
        ],
      ),
    );
  }
}

class _SignedOutView extends StatelessWidget {
  const _SignedOutView({required this.onSignIn});

  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.r),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CompassMark(size: 100),
            SizedBox(height: 16.h),
            Text(
              context.tr('shared_sign_in_title'),
              textAlign: TextAlign.center,
              style: GoogleFonts.dmSerifDisplay(
                fontSize: 24.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              context.tr('shared_sign_in_body'),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 24.h),
            FilledButton.icon(
              onPressed: onSignIn,
              icon: const Icon(Icons.login),
              label: Text(context.tr('sign_in')),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_outlined, size: 40),
          SizedBox(height: 12.h),
          Text(context.tr('shared_load_error')),
          TextButton(
            onPressed: onRetry,
            child: Text(context.tr('shared_retry')),
          ),
        ],
      ),
    );
  }
}

class _CreateSharedPlanDialog extends StatefulWidget {
  const _CreateSharedPlanDialog();

  @override
  State<_CreateSharedPlanDialog> createState() =>
      _CreateSharedPlanDialogState();
}

class _CreateSharedPlanDialogState extends State<_CreateSharedPlanDialog> {
  final _title = TextEditingController();
  final _firstStop = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _firstStop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.people_alt_outlined),
          SizedBox(width: 8.w),
          Expanded(child: Text(context.tr('shared_create'))),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _title,
            autofocus: true,
            decoration: InputDecoration(
              labelText: context.tr('shared_plan_title'),
              hintText: context.tr('shared_plan_title_hint'),
            ),
          ),
          SizedBox(height: 12.h),
          TextField(
            controller: _firstStop,
            decoration: InputDecoration(
              labelText: context.tr('shared_first_stop'),
              prefixIcon: const Icon(Icons.place_outlined),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.tr('cancel')),
        ),
        FilledButton(
          onPressed: () {
            if (_title.text.trim().isEmpty) return;
            Navigator.of(
              context,
            ).pop((title: _title.text, firstStop: _firstStop.text));
          },
          child: Text(context.tr('shared_create_action')),
        ),
      ],
    );
  }
}

/// Live detail page for one shared plan; edits stream to every companion.
class SharedPlanDetailScreen extends StatelessWidget {
  const SharedPlanDetailScreen({
    super.key,
    required this.planId,
    required this.service,
    this.initialPlan,
  });

  final String planId;
  final SharedPlanService service;
  final SharedPlan? initialPlan;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<SharedPlan?>(
      stream: service.watchPlan(planId),
      initialData: initialPlan,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: Text(context.tr('shared_plans'))),
            body: _ErrorView(onRetry: () => Navigator.of(context).maybePop()),
          );
        }
        final plan = snapshot.data;
        if (plan == null) {
          return Scaffold(
            appBar: AppBar(title: Text(context.tr('shared_plans'))),
            body: snapshot.connectionState == ConnectionState.waiting
                ? const Center(child: CircularProgressIndicator())
                : Center(child: Text(context.tr('shared_plan_gone'))),
          );
        }
        Future<void> run(Future<void> Function() action) async {
          try {
            await action();
          } catch (error) {
            if (!context.mounted) return;
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(_errorText(error))));
          }
        }

        return Scaffold(
          appBar: AppBar(title: Text(plan.title)),
          body: SafeArea(
            child: SharedPlanDetailView(
              plan: plan,
              currentUid: service.currentUid,
              onRename: (title) => run(() => service.renamePlan(plan, title)),
              onAddStop: (stop) =>
                  run(() => service.updateStops(plan, [...plan.stops, stop])),
              onEditStop: (stop) => run(
                () => service.updateStops(plan, [
                  for (final existing in plan.stops)
                    existing.id == stop.id ? stop : existing,
                ]),
              ),
              onDeleteStop: (stop) => run(
                () => service.updateStops(
                  plan,
                  plan.stops.where((s) => s.id != stop.id).toList(),
                ),
              ),
              onInvite: (identifier, role) => run(() async {
                await service.inviteCompanion(
                  plan,
                  identifier: identifier,
                  role: role,
                );
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(context.tr('shared_invite_sent'))),
                );
              }),
              onChangeRole: (uid, role) =>
                  run(() => service.changeMemberRole(plan, uid, role)),
              onRemoveMember: (uid) =>
                  run(() => service.removeMember(plan, uid)),
              onRevokeInvite: (email) =>
                  run(() => service.revokeInvite(plan, email)),
              onLeave: () => run(() async {
                await service.leavePlan(plan);
                if (context.mounted) Navigator.of(context).maybePop();
              }),
              onDelete: () => run(() async {
                await service.deletePlan(plan);
                if (context.mounted) Navigator.of(context).maybePop();
              }),
            ),
          ),
        );
      },
    );
  }
}

/// The plan page body, separated from Firestore so role behaviour
/// (viewer read-only, editor edits, owner manages members) is widget
/// testable with plain callbacks.
class SharedPlanDetailView extends StatefulWidget {
  const SharedPlanDetailView({
    super.key,
    required this.plan,
    required this.currentUid,
    this.onRename,
    this.onAddStop,
    this.onEditStop,
    this.onDeleteStop,
    this.onInvite,
    this.onChangeRole,
    this.onRemoveMember,
    this.onRevokeInvite,
    this.onLeave,
    this.onDelete,
  });

  final SharedPlan plan;
  final String? currentUid;
  final Future<void> Function(String title)? onRename;
  final Future<void> Function(SharedPlanStop stop)? onAddStop;
  final Future<void> Function(SharedPlanStop stop)? onEditStop;
  final Future<void> Function(SharedPlanStop stop)? onDeleteStop;
  final Future<void> Function(String identifier, SharedPlanRole role)? onInvite;
  final Future<void> Function(String uid, SharedPlanRole role)? onChangeRole;
  final Future<void> Function(String uid)? onRemoveMember;
  final Future<void> Function(String email)? onRevokeInvite;
  final Future<void> Function()? onLeave;
  final Future<void> Function()? onDelete;

  @override
  State<SharedPlanDetailView> createState() => _SharedPlanDetailViewState();
}

class _SharedPlanDetailViewState extends State<SharedPlanDetailView> {
  int _day = 1;
  SharedPlanRole _inviteRole = SharedPlanRole.editor;
  final _inviteController = TextEditingController();

  @override
  void dispose() {
    _inviteController.dispose();
    super.dispose();
  }

  SharedPlan get plan => widget.plan;
  SharedPlanRole? get _role => plan.roleFor(widget.currentUid);
  bool get _canEdit => _role?.canEdit ?? false;
  bool get _isOwner => plan.isOwner(widget.currentUid);

  Future<void> _stopDialog({SharedPlanStop? existing}) async {
    final result = await showDialog<({String title, String note, int day})>(
      context: context,
      builder: (_) => _StopDialog(existing: existing, initialDay: _day),
    );
    if (result == null) return;
    if (existing == null) {
      await widget.onAddStop?.call(
        SharedPlanStop(
          id: 'stop-${DateTime.now().microsecondsSinceEpoch}',
          title: result.title.trim(),
          dayIndex: result.day,
          note: result.note.trim(),
        ),
      );
      setState(() => _day = result.day);
    } else {
      await widget.onEditStop?.call(
        existing.copyWith(
          title: result.title.trim(),
          note: result.note.trim(),
          dayIndex: result.day,
        ),
      );
    }
  }

  Future<void> _renameDialog() async {
    final controller = TextEditingController(text: plan.title);
    final title = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.tr('shared_rename')),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(dialogContext.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: Text(dialogContext.tr('shared_save')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (title != null && title.trim().isNotEmpty) {
      await widget.onRename?.call(title);
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.tr('shared_delete')),
        content: Text(dialogContext.tr('shared_delete_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(dialogContext.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(dialogContext.tr('shared_delete')),
          ),
        ],
      ),
    );
    if (confirmed == true) await widget.onDelete?.call();
  }

  @override
  Widget build(BuildContext context) {
    final stops = plan.stopsForDay(_day);
    final members = plan.members.entries.toList()
      ..sort((a, b) => a.value.index.compareTo(b.value.index));
    return ListView(
      padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 32.h),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CompassMark(size: 44),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    plan.title,
                    style: GoogleFonts.dmSerifDisplay(
                      fontSize: 26.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (_role != null) _RoleBadge(role: _role!),
                ],
              ),
            ),
            if (_canEdit && widget.onRename != null)
              IconButton(
                icon: const Icon(Icons.drive_file_rename_outline),
                tooltip: context.tr('shared_rename'),
                onPressed: _renameDialog,
              ),
          ],
        ),
        if (_role == SharedPlanRole.viewer) ...[
          SizedBox(height: 12.h),
          Row(
            children: [
              Icon(
                Icons.lock_outline,
                size: 18.sp,
                color: TripColors.brassText,
              ),
              SizedBox(width: 8.w),
              Expanded(child: Text(context.tr('shared_viewer_readonly'))),
            ],
          ),
        ],
        SizedBox(height: 20.h),
        _sectionTitle(context, Icons.place_outlined, 'shared_stops'),
        SizedBox(height: 8.h),
        // One horizontally scrollable row of days, never wrapping.
        SizedBox(
          height: 44.h,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (var day = 1; day <= 7; day++)
                Padding(
                  padding: EdgeInsetsDirectional.only(end: 8.w),
                  child: ChoiceChip(
                    avatar: Icon(Icons.calendar_month_outlined, size: 18.sp),
                    label: Text('${context.tr('shared_day')} $day'),
                    selected: _day == day,
                    onSelected: (_) => setState(() => _day = day),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: 8.h),
        if (stops.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 16.h),
            child: Text(context.tr('shared_no_stops')),
          )
        else
          for (var i = 0; i < stops.length; i++)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(child: Text('${i + 1}')),
              title: Text(stops[i].title),
              subtitle: stops[i].note.isEmpty ? null : Text(stops[i].note),
              trailing: _canEdit
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          tooltip: context.tr('shared_edit_stop'),
                          onPressed: widget.onEditStop == null
                              ? null
                              : () => _stopDialog(existing: stops[i]),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          tooltip: context.tr('shared_remove'),
                          onPressed: widget.onDeleteStop == null
                              ? null
                              : () => widget.onDeleteStop!(stops[i]),
                        ),
                      ],
                    )
                  : null,
            ),
        if (_canEdit && widget.onAddStop != null) ...[
          SizedBox(height: 8.h),
          OutlinedButton.icon(
            onPressed: () => _stopDialog(),
            icon: const Icon(Icons.add_location_alt_outlined),
            label: Text(context.tr('shared_add_stop')),
          ),
        ],
        SizedBox(height: 24.h),
        const RouteDivider(),
        SizedBox(height: 16.h),
        _sectionTitle(context, Icons.people_alt_outlined, 'shared_members'),
        for (final member in members)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(child: Icon(_roleIcon(member.value))),
            title: Text(
              member.key == widget.currentUid
                  ? context.tr('shared_you')
                  : (plan.memberEmails[member.key] ??
                        context.tr('shared_unknown_member')),
            ),
            subtitle: Text(context.tr(member.value.labelKey)),
            trailing: _isOwner && member.key != plan.ownerUid
                ? PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'remove') {
                        widget.onRemoveMember?.call(member.key);
                      } else {
                        widget.onChangeRole?.call(
                          member.key,
                          SharedPlanRole.fromWire(value) ??
                              SharedPlanRole.viewer,
                        );
                      }
                    },
                    itemBuilder: (menuContext) => [
                      PopupMenuItem(
                        value: SharedPlanRole.editor.wire,
                        child: Text(
                          menuContext.tr(SharedPlanRole.editor.labelKey),
                        ),
                      ),
                      PopupMenuItem(
                        value: SharedPlanRole.viewer.wire,
                        child: Text(
                          menuContext.tr(SharedPlanRole.viewer.labelKey),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'remove',
                        child: Text(menuContext.tr('shared_remove')),
                      ),
                    ],
                  )
                : null,
          ),
        if (plan.invites.isNotEmpty) ...[
          SizedBox(height: 12.h),
          _sectionTitle(context, Icons.mail_outline, 'shared_pending_invites'),
          for (final invite in plan.invites.entries)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                child: Icon(Icons.hourglass_empty_outlined),
              ),
              title: Text(invite.key),
              subtitle: Text(context.tr(invite.value.labelKey)),
              trailing: _isOwner && widget.onRevokeInvite != null
                  ? IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: context.tr('shared_remove'),
                      onPressed: () => widget.onRevokeInvite!(invite.key),
                    )
                  : null,
            ),
        ],
        if (_isOwner && widget.onInvite != null) ...[
          SizedBox(height: 20.h),
          _sectionTitle(
            context,
            Icons.group_add_outlined,
            'shared_invite_title',
          ),
          SizedBox(height: 8.h),
          TextField(
            controller: _inviteController,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              hintText: context.tr('shared_invite_hint'),
              prefixIcon: const Icon(Icons.person_add_alt_outlined),
              border: const OutlineInputBorder(),
            ),
          ),
          SizedBox(height: 8.h),
          // One horizontally scrollable row of role choices.
          SizedBox(
            height: 48.h,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final role in const [
                  SharedPlanRole.editor,
                  SharedPlanRole.viewer,
                ])
                  Padding(
                    padding: EdgeInsetsDirectional.only(end: 8.w),
                    child: ChoiceChip(
                      avatar: Icon(_roleIcon(role), size: 18.sp),
                      label: Text(context.tr(role.labelKey)),
                      selected: _inviteRole == role,
                      onSelected: (_) => setState(() => _inviteRole = role),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: 8.h),
          FilledButton.icon(
            onPressed: () async {
              final identifier = _inviteController.text.trim();
              if (identifier.isEmpty) return;
              await widget.onInvite!(identifier, _inviteRole);
              _inviteController.clear();
            },
            icon: const Icon(Icons.send_outlined),
            label: Text(context.tr('shared_invite_action')),
          ),
        ],
        SizedBox(height: 24.h),
        if (_isOwner && widget.onDelete != null)
          OutlinedButton.icon(
            onPressed: _confirmDelete,
            icon: const Icon(Icons.delete_outline),
            label: Text(context.tr('shared_delete')),
          )
        else if (!_isOwner && _role != null && widget.onLeave != null)
          OutlinedButton.icon(
            onPressed: () => widget.onLeave!(),
            icon: const Icon(Icons.exit_to_app_outlined),
            label: Text(context.tr('shared_leave')),
          ),
      ],
    );
  }

  Widget _sectionTitle(BuildContext context, IconData icon, String key) {
    return Row(
      children: [
        Icon(icon, size: 20.sp, color: Theme.of(context).colorScheme.primary),
        SizedBox(width: 8.w),
        Expanded(
          child: Text(
            context.tr(key),
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 20.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}

class _StopDialog extends StatefulWidget {
  const _StopDialog({required this.existing, required this.initialDay});

  final SharedPlanStop? existing;
  final int initialDay;

  @override
  State<_StopDialog> createState() => _StopDialogState();
}

class _StopDialogState extends State<_StopDialog> {
  late final _title = TextEditingController(text: widget.existing?.title);
  late final _note = TextEditingController(text: widget.existing?.note);
  late int _day = widget.existing?.dayIndex ?? widget.initialDay;

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        context.tr(
          widget.existing == null ? 'shared_add_stop' : 'shared_edit_stop',
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _title,
            autofocus: true,
            decoration: InputDecoration(
              labelText: context.tr('shared_stop_title'),
              prefixIcon: const Icon(Icons.place_outlined),
            ),
          ),
          SizedBox(height: 12.h),
          TextField(
            controller: _note,
            decoration: InputDecoration(
              labelText: context.tr('shared_stop_note'),
              prefixIcon: const Icon(Icons.sticky_note_2_outlined),
            ),
          ),
          SizedBox(height: 12.h),
          SizedBox(
            height: 44.h,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (var day = 1; day <= 7; day++)
                  Padding(
                    padding: EdgeInsetsDirectional.only(end: 8.w),
                    child: ChoiceChip(
                      label: Text('${context.tr('shared_day')} $day'),
                      selected: _day == day,
                      onSelected: (_) => setState(() => _day = day),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.tr('cancel')),
        ),
        FilledButton(
          onPressed: () {
            if (_title.text.trim().isEmpty) return;
            Navigator.of(
              context,
            ).pop((title: _title.text, note: _note.text, day: _day));
          },
          child: Text(context.tr('shared_save')),
        ),
      ],
    );
  }
}
