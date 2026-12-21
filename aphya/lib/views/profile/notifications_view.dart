import 'package:flutter/material.dart';

import '../../api/session.dart';
import '../../components/ui.dart';
import '../../utils/app_colors.dart';

class NotificationsView extends StatelessWidget {
  const NotificationsView({super.key});

  @override
  Widget build(BuildContext context) {
    final api = SessionScope.of(context).api;
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: ApiLoader(
        load: () => api.get('notifications/', query: {'mark': 'read'}),
        builder: (context, data, reload) {
          final items = listOf(data['items']);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              if (items.isEmpty)
                const EmptyState(
                  icon: Icons.notifications_none_rounded,
                  title: 'Aucune notification',
                )
              else
                for (final n in items) ...[
                  AppCard(
                    borderColor: n['is_read'] == true
                        ? null
                        : AppColors.primaryLine,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          n['title'] as String,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          n['message'] as String,
                          style: const TextStyle(
                            color: AppColors.textBody,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          n['date'] as String,
                          style: const TextStyle(
                            color: AppColors.textHint,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
            ],
          );
        },
      ),
    );
  }
}
