import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../../data/project_store.dart';
import '../../data/settings_repository.dart';
import '../../res/tailwind_ext.dart';
import '../common/format.dart';

class ProjectCard extends StatelessWidget {
  final ProjectSummary project;
  final AppSettings settings;
  final VoidCallback onTap;
  final VoidCallback onMore;

  const ProjectCard({
    super.key,
    required this.project,
    required this.settings,
    required this.onTap,
    required this.onMore,
  });

  @override
  Widget build(BuildContext context) {
    final thumb = project.thumbnail.existsSync()
        ? project.thumbnail.path.image.sInfinity.cover.roundedT12.mk
        : container.key(const Key('thumb-placeholder')).divider.roundedT12.sInfinity.mk;
    return container.card.rounded12.cardShadow.child(
      column.crossStart.children([
        container.expanded.child(stack.children([
          thumb,
          positioned.t4.r4.child(
                container.key(Key('more-${project.id}')).child(
                      Icons.more_horiz.icon.ink.s20.mk.iconClick(onTap: onMore),
                    ),
              ),
        ])),
        column.crossStart.p10.spacing2.children([
          project.name.text.ink.f14.medium.maxLine1.ellipsis.mk,
          formatBoardSummary(
            board: project.board,
            cols: project.cols,
            rows: project.rows,
            pitchMm: settings.pitchMm,
            shrinkPct: settings.shrinkPct,
          ).text.inkSub.f11.maxLine1.ellipsis.mk,
          formatDate(project.updatedAt).text.inkSub.f11.mk,
        ]),
      ]),
    ).click(onTap: onTap);
  }
}
