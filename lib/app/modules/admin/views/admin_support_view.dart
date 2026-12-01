import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/admin_models.dart';
import '../constants/admin_constants.dart';
import '../controllers/admin_support_controller.dart';
import '../widgets/admin_shell.dart';

/// Admin â€” Customer Support queries: Open / Resolved.
class AdminSupportView extends GetView<AdminSupportController> {
  const AdminSupportView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => AdminShell(
        title: AdminStrings.supportQueries,
        currentIndex: controller.currentTab.value,
        onTabSelected: controller.onTabSelected,
        child: RefreshIndicator(
          onRefresh: controller.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AdminSizes.pagePadding,
              16,
              AdminSizes.pagePadding,
              AdminSizes.listBottomPadding,
            ),
            children: [
              Obx(
                () => AdminFilterChips(
                  labels: AdminSupportController.filters,
                  selectedIndex: controller.selectedFilter.value,
                  onSelected: controller.selectFilter,
                ),
              ),
              const SizedBox(height: 20),
              Obx(() {
                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }
                final error = controller.errorMessage.value;
                final items = controller.queries.toList();
                if (items.isEmpty) {
                  return Text(
                    error.isNotEmpty ? error : AdminStrings.supportEmpty,
                    style: AdminStyle.cardMeta,
                  );
                }
                return Column(
                  children: [
                    for (final query in items) ...[
                      _QueryCard(query: query, controller: controller),
                      const SizedBox(height: AdminSizes.listGap),
                    ],
                  ],
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

class _QueryCard extends StatelessWidget {
  const _QueryCard({required this.query, required this.controller});

  final SupportQuery query;
  final AdminSupportController controller;

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String _when(DateTime t) {
    final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final minute = t.minute.toString().padLeft(2, '0');
    final ampm = t.hour < 12 ? 'am' : 'pm';
    return '${t.day} ${_months[t.month - 1]} ${t.year}, $hour:$minute $ampm';
  }

  @override
  Widget build(BuildContext context) {
    final contact = [
      query.senderEmail,
      query.senderPhone,
    ].where((part) => part.isNotEmpty).join(' Â· ');
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  query.senderLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AdminStyle.cardTitle,
                ),
              ),
              if (query.roleLabel.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE4F2EE),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    query.roleLabel,
                    style: const TextStyle(
                      color: AdminPalette.green,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          if (contact.isNotEmpty) ...[
            const SizedBox(height: 4),
            SelectableText(contact, style: AdminStyle.cardMeta),
          ],
          const SizedBox(height: 4),
          Text(
            [
              _when(query.createdAt),
              if (query.platform.isNotEmpty) query.platform,
            ].join(' Â· '),
            style: AdminStyle.cardMeta,
          ),
          const SizedBox(height: 12),
          SelectableText(
            query.message,
            style: const TextStyle(
              color: AdminPalette.heading,
              fontSize: 15,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Obx(() {
            final busy = controller.busyId.value == query.id;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (query.senderEmail.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () => controller.email(query),
                    icon: const Icon(Icons.mail_outline, size: 18),
                    label: const Text(AdminStrings.supportEmail),
                  ),
                if (query.senderPhone.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () => controller.call(query),
                    icon: const Icon(Icons.call_outlined, size: 18),
                    label: const Text(AdminStrings.supportCall),
                  ),
                FilledButton(
                  onPressed: busy
                      ? null
                      : () => controller.setResolved(
                          query,
                          resolved: !query.isResolved,
                        ),
                  child: Text(
                    query.isResolved
                        ? AdminStrings.supportReopen
                        : AdminStrings.supportMarkResolved,
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}
