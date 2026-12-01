import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/models/admin_models.dart';
import '../../../data/providers/api_exception.dart';
import '../constants/admin_constants.dart';
import '../widgets/admin_nav.dart';
import 'admin_controller.dart';

/// Admin â€” what people sent from the Customer Support page, and who sent it,
/// so an admin can email or call them back and mark it resolved.
class AdminSupportController extends AdminBaseController {
  @override
  int get tabIndex => AdminNav.users;

  static const filters = <String>[
    AdminStrings.supportOpen,
    AdminStrings.supportResolved,
  ];
  static const _statuses = <String>['open', 'resolved'];

  final queries = <SupportQuery>[].obs;
  final isLoading = false.obs;
  final selectedFilter = 0.obs;

  /// The query being marked resolved or reopened.
  final busyId = ''.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final data = await adminService.getSupportQueries(
        status: _statuses[selectedFilter.value],
      );
      final items = data is Map ? data['items'] : data;
      queries.assignAll(
        items is List
            ? items.whereType<Map>().map((e) => SupportQuery.fromJson(e.cast()))
            : const <SupportQuery>[],
      );
    } on ApiException catch (error) {
      Get.log('Support queries load failed: $error');
      showError(error);
    } finally {
      isLoading.value = false;
    }
  }

  void selectFilter(int index) {
    if (index == selectedFilter.value) return;
    selectedFilter.value = index;
    load();
  }

  /// Opens the phone's email app, addressed to the sender, quoting the query.
  Future<void> email(SupportQuery query) async {
    if (query.senderEmail.isEmpty) {
      _snack(AdminStrings.supportEmail, AdminStrings.supportNoContact);
      return;
    }
    final greeting = query.senderName.isEmpty
        ? 'Hi,'
        : 'Hi ${query.senderName},';
    final uri = Uri(
      scheme: 'mailto',
      path: query.senderEmail,
      query: _encode({
        'subject': AdminStrings.supportMailSubject,
        'body': '$greeting\n\n\n\n---\nYour message:\n${query.message}',
      }),
    );
    if (!await launchUrl(uri)) {
      _snack(AdminStrings.supportEmail, AdminStrings.supportNoMailApp);
    }
  }

  Future<void> call(SupportQuery query) async {
    if (query.senderPhone.isEmpty) {
      _snack(AdminStrings.supportCall, AdminStrings.supportNoContact);
      return;
    }
    if (!await launchUrl(Uri(scheme: 'tel', path: query.senderPhone))) {
      _snack(AdminStrings.supportCall, AdminStrings.supportNoPhoneApp);
    }
  }

  Future<void> setResolved(SupportQuery query, {required bool resolved}) async {
    if (busyId.value.isNotEmpty) return;
    busyId.value = query.id;
    try {
      await adminService.setSupportQueryResolved(query.id, resolved: resolved);
      // It moves to the other tab.
      queries.removeWhere((q) => q.id == query.id);
    } on ApiException catch (error) {
      _snack(AdminStrings.errorTitle, error.message);
    } finally {
      busyId.value = '';
    }
  }

  /// mailto needs %20 for spaces, not the + that Uri's query encoding uses.
  static String _encode(Map<String, String> params) => params.entries
      .map(
        (e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}',
      )
      .join('&');

  void _snack(String title, String message) => Get.snackbar(
    title,
    message,
    duration: AdminDurations.snackbar,
    snackPosition: SnackPosition.BOTTOM,
  );
}
