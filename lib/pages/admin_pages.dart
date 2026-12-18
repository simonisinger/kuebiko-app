import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show JobStatus, JobType, User;

import '../data/app_state.dart';
import '../data/models.dart';
import '../dialogs/user_dialog.dart';
import '../generated/i18n/app_localizations.dart';
import '../l10n.dart';
import '../theme/kuebiko_theme.dart';
import '../widget/feedback.dart';
import '../widget/review_card.dart';
import 'message_page.dart';

/// Title and content in a readable width.
class AdminPage extends StatelessWidget {
  const AdminPage({
    super.key,
    required this.title,
    required this.children,
    this.trailing,
    this.backTo,
    this.maxWidth = 820,
  });

  final String title;
  final Widget? trailing;
  final List<Widget> children;

  /// The page above this one and its name.
  final (String, String)? backTo;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final gutter = Dimens.gutter(context);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(gutter, backTo == null ? 28 : 14, gutter, 48),
      child: Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (backTo case (final path, final label))
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(padding: const EdgeInsets.only(right: 10)),
                    onPressed: () => context.canPop() ? context.pop() : context.go(path),
                    icon: const Icon(Icons.arrow_back, size: 18),
                    label: Text(label),
                  ),
                ),
              // the button moves below the title where there is no room
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 16,
                runSpacing: 12,
                children: [PageTitle(title), ?trailing],
              ),
              const SizedBox(height: 16),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

/// The jobs of the server and uploads of this device; for admins also what waits for a decision.
class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _refresh());
  }

  void _refresh() {
    if (mounted) AppScope.read(context).loadTasks().catchError((_) {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    final jobs = state.jobs;
    return AdminPage(
      title: l.tasks,
      children: [
        if (state.reviews.isNotEmpty) ...[
          Text(l.toReview, style: text.titleLarge),
          const SizedBox(height: 4),
          Text(l.toReviewHint, style: text.bodySmall),
          const SizedBox(height: 12),
          for (final review in state.reviews) ReviewCard(key: ValueKey(review.id), review: review),
          const SizedBox(height: 20),
          Text(l.history, style: text.titleLarge),
        ],
        if (jobs.isEmpty) Text(l.noTasks),
        for (final job in jobs) _JobRow(job: job),
      ],
    );
  }
}

String _describeJob(AppLocalizations l, JobInfo job) {
  final what = switch (job.type) {
    null => l.jobUpload,
    JobType.import => l.jobImport,
    JobType.scan => l.jobScan,
    JobType.metadataRefresh => l.jobMetadata,
    JobType.convert => l.convertTo((job.format ?? '').toUpperCase()),
  };
  return job.library == null || job.library == job.title ? what : '$what · ${job.library}';
}

class _JobRow extends StatelessWidget {
  const _JobRow({required this.job});

  final JobInfo job;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final progress = job.progress;
    final failed = job.hasFailed;
    final running = progress != null && !job.isDone && !failed;
    final label = failed
        ? l.jobFailed
        : job.isDone
        ? l.jobDone
        : job.status == JobStatus.expired
        ? l.jobExpired
        : running
        ? '${(progress * 100).round()} %'
        : l.jobWaiting;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: KuebikoColors.of(context).hairline)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(job.title, style: text.titleSmall),
                Text(_describeJob(l, job), style: text.bodySmall),
                if (failed && job.error != null)
                  Text(job.error!, style: text.bodySmall?.copyWith(color: scheme.error)),
                if (running) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      color: scheme.brightness == Brightness.dark ? Brand.shadow2 : Brand.highlight,
                      backgroundColor: KuebikoColors.of(context).hairline,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 16),
          Text(label, style: text.titleSmall?.copyWith(color: failed ? scheme.error : null)),
          if (failed && job.taskId != null)
            IconButton(
              tooltip: l.tryAgain,
              icon: const Icon(Icons.refresh),
              onPressed: () => attempt(context, () => state.retry(job)),
            ),
          if (failed && job.taskId == null)
            IconButton(tooltip: l.remove, icon: const Icon(Icons.close), onPressed: () => state.dismiss(job)),
        ],
      ),
    );
  }
}

class UsersPage extends StatelessWidget {
  const UsersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    return Loaded(
      load: state.users,
      builder: (context, users, reload) {
        final admins = users.where((u) => u.isAdmin).length;
        Future<void> edit(User? user) async {
          final changed = await showDialog<bool>(
            context: context,
            builder: (_) => UserDialog(user: user, isLastAdmin: user != null && user.isAdmin && admins == 1),
          );
          if (changed == true) reload();
        }

        return AdminPage(
          title: l.users,
          trailing: FilledButton.icon(
            onPressed: () => edit(null),
            icon: const Icon(Icons.person_add_alt),
            label: Text(l.createAccount),
          ),
          children: [
            for (final user in users) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: scheme.secondaryContainer,
                  foregroundColor: scheme.onSecondaryContainer,
                  child: Text(user.name.isEmpty ? '?' : user.name.characters.first.toUpperCase()),
                ),
                title: Text(user.name),
                subtitle: Text(user.email),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(user.isAdmin ? l.admin : l.user, style: Theme.of(context).textTheme.bodySmall),
                    IconButton(
                      tooltip: l.editNamed(user.name),
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => edit(user),
                    ),
                  ],
                ),
              ),
              const Divider(),
            ],
          ],
        );
      },
    );
  }
}
