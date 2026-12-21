import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import 'page.dart';
import 'pressable.dart';

/// Une entrée de liste groupée (comme les réglages de WhatsApp).
class MenuItem {
  const MenuItem(
    this.icon,
    this.label, {
    this.onTap,
    this.subtitle,
    this.color = AppColors.primary,
    this.badge = 0,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback? onTap;
  final Color color;
  final int badge;
  final Widget? trailing;
}

/// Groupe d'entrées dans une carte, avec titre facultatif.
class MenuGroup extends StatelessWidget {
  const MenuGroup({super.key, required this.items, this.title});

  final String? title;
  final List<MenuItem> items;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (title != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
          child: Text(
            title!,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
            ),
          ),
        ),
      Material(
        color: AppColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
        child: Column(
          children: [
            for (final (i, it) in items.indexed) ...[
              if (i > 0) const Divider(height: 1, indent: 62),
              Pressable(
                enabled: it.onTap != null,
                scale: 0.98,
                child: InkWell(
                  onTap: it.onTap,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: it.color.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(it.icon, size: 19, color: it.color),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                it.label,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                  color: it.color == AppColors.danger
                                      ? AppColors.danger
                                      : AppColors.textPrimary,
                                ),
                              ),
                              if (it.subtitle != null)
                                Text(
                                  it.subtitle!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12.5,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (it.badge > 0) ...[
                          CountBadge(it.badge),
                          const SizedBox(width: 6),
                        ],
                        it.trailing ??
                            (it.onTap == null
                                ? const SizedBox.shrink()
                                : const Icon(
                                    Icons.chevron_right_rounded,
                                    color: AppColors.textHint,
                                  )),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}
