import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:morphie/l10n/l10n.dart';
import 'package:morphie/services/link/desktop/link_desktop_host.dart';
import 'package:morphie/services/link/link_library_jobs.dart';
import 'package:morphie/theme/app_tokens.dart';
import 'package:morphie/theme/morphie_theme.dart';
import 'package:morphie/utils/desktop_platform.dart';
import 'package:morphie/widgets/app_bottom_sheet.dart';
import 'package:morphie/widgets/desktop/network_desktop_list.dart'
    show NetworkDesktopNote;
import 'package:morphie/widgets/error_card.dart';
import 'package:morphie/widgets/link/link_library_actions.dart';
import 'package:morphie/widgets/motion/step_swap.dart';
import 'package:morphie/widgets/settings_group.dart';

Future<void> showDesktopLinkLibraryJobs(BuildContext context) =>
    showAppScrollableBottomSheet<void>(
      context: context,
      title: context.l10n.linkFileJobs,
      builder: (context, scroll) =>
          DesktopLinkLibraryJobsView(scrollController: scroll),
    );

/// All phones' file changes on this computer, including completed work from
/// a phone that has disconnected. No phone connection is needed to read them.
class DesktopLinkLibraryJobsView extends ConsumerWidget {
  const DesktopLinkLibraryJobsView({super.key, this.scrollController});

  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(linkDesktopHostProvider);
    final host = ref.read(linkDesktopHostProvider.notifier);
    final jobs = state.libraryJobs.reversed
        .where(
          (entry) =>
              entry.job.action != LinkLibraryAction.readMetadata &&
              entry.job.action != LinkLibraryAction.reEnrichPreview,
        )
        .toList();
    final tokens = context.tokens;
    // morphie on a computer: plain rows with hairlines, and a gray line
    // while there are none.
    if (context.ismorphie && isDesktopPlatform) {
      return ListView(
        controller: scrollController,
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
        children: [
          if (jobs.isEmpty)
            NetworkDesktopNote(
              message: context.l10n.linkFileJobsEmpty,
              detail: context.l10n.linkDesktopFileJobsEmptyMessage,
            )
          else
            for (final (i, entry) in jobs.indexed)
              LinkLibraryJobRow(
                key: ValueKey('${entry.deviceId}:${entry.job.id}'),
                job: entry.job,
                deviceName: host.deviceName(entry.deviceId),
                showDivider: i < jobs.length - 1,
                onCancel: () async {
                  host.cancelLibraryJob(entry.deviceId, entry.job.id);
                  return true;
                },
              ),
        ],
      );
    }
    final Widget content = jobs.isEmpty
        ? EmptyState(
            key: const ValueKey('empty'),
            icon: Icons.history,
            title: context.l10n.linkFileJobsEmpty,
            message: context.l10n.linkDesktopFileJobsEmptyMessage,
          )
        : SettingsGroup(
            key: const ValueKey('jobs'),
            children: [
              for (final (i, entry) in jobs.indexed)
                LinkLibraryJobRow(
                  key: ValueKey('${entry.deviceId}:${entry.job.id}'),
                  job: entry.job,
                  deviceName: host.deviceName(entry.deviceId),
                  showDivider: i < jobs.length - 1,
                  onCancel: () async {
                    host.cancelLibraryJob(entry.deviceId, entry.job.id);
                    return true;
                  },
                ),
            ],
          );
    // Refreshed Material: the sheet's own edges, as the Devices sheet has,
    // and the first job fades in over the empty state.
    final refreshed = materialRefreshedLayout(context);
    return ListView(
      controller: scrollController,
      shrinkWrap: true,
      padding: refreshed
          ? EdgeInsets.only(bottom: tokens.gapLg)
          : EdgeInsets.fromLTRB(tokens.gapMd, 0, tokens.gapMd, tokens.gapLg),
      children: [
        if (refreshed)
          StepSwap(value: jobs.isEmpty, step: 0, child: content)
        else
          content,
      ],
    );
  }
}
