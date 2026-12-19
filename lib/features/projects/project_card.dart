import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../../data/project_store.dart';
import '../../data/settings_repository.dart';
import '../../res/tailwind_ext.dart';
import '../common/candy/candy_card.dart';
import '../common/format.dart';

class ProjectCard extends StatelessWidget {
  final ProjectSummary project;
  final AppSettings settings;
  final VoidCallback onTap;
  final VoidCallback onMore;

  /// One of the bundled sample works: shows the yellow 「示例」 badge.
  final bool isSample;

  const ProjectCard({
    super.key,
    required this.project,
    required this.settings,
    required this.onTap,
    required this.onMore,
    this.isSample = false,
  });

  @override
  Widget build(BuildContext context) {
    final thumb = project.thumbnail.existsSync()
        ? project.thumbnail.path.image.sInfinity.cover.rounded14.mk
        : container.key(const Key('thumb-placeholder')).divider.rounded14.sInfinity.mk;
    return CandyCard(
      onTap: onTap,
      padding: const EdgeInsets.all(8),
      child: column.crossStart.children([
        container.expanded.child(stack.children([
          thumb,
          if (isSample)
            positioned.t6.l6.child(
              container.key(Key('sample-badge-${project.id}')).candyYellow.rounded8.ph8.pv2
                  .child('示例'.text.ink.f11.bold.mk),
            ),
          positioned.t2.r2.child(
            container.key(Key('more-${project.id}')).card.rounded12.child(
                  Icons.more_horiz.icon.ink.s20.mk.iconClick(onTap: onMore),
                ),
          ),
        ])),
        column.crossStart.pt8.ph4.pb2.spacing2.children([
          project.name.text.ink.f14.bold.maxLine1.ellipsis.mk,
          formatBoardSummary(
            board: project.board,
            cols: project.cols,
            rows: project.rows,
            pitchMm: settings.pitchMm,
            shrinkPct: settings.shrinkPct,
          ).text.inkSub.f11.maxLine1.ellipsis.mk,
        ]),
      ]),
    );
  }
}
