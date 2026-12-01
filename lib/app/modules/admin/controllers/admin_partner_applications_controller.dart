import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../../data/constants/api_endpoints.dart';
import '../../../data/models/admin_models.dart';
import '../../../data/providers/api_exception.dart';
import '../../../data/services/admin_service.dart';
import '../../../widgets/trip_loader.dart';
import '../constants/admin_constants.dart';
import '../widgets/admin_nav.dart';
import 'admin_controller.dart';
import '../../../widgets/text_input_dialog.dart';

/// Admin — the queue of people asking to become partners.
///
/// Approving makes the applicant a partner (from their next token refresh);
/// rejecting lets them apply again. Both work only while pending.
class AdminPartnerApplicationsController extends AdminBaseController {
  @override
  int get tabIndex => AdminNav.users;

  static const filters = <String>[
    AdminStrings.filterPending,
    AdminStrings.filterApproved,
    AdminStrings.filterRejected,
  ];
  static const _statuses = <String>['pending', 'approved', 'rejected'];

  final applications = <PartnerApplication>[].obs;
  final isLoading = false.obs;
  final selectedFilter = 0.obs;

  /// The application currently being approved or rejected.
  final busyId = ''.obs;

  /// The row showing its full details.
  final expandedId = ''.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final data = await adminService.getPartnerApplications(
        status: _statuses[selectedFilter.value],
      );
      final items = data is Map ? data['items'] : data;
      applications.assignAll(
        items is List
            ? items.whereType<Map>().map(
                (e) => PartnerApplication.fromJson(e.cast()),
              )
            : const <PartnerApplication>[],
      );
    } on ApiException catch (error) {
      Get.log('Partner applications load failed: $error');
      showError(error);
    } finally {
      isLoading.value = false;
    }
  }

  void selectFilter(int index) {
    if (index == selectedFilter.value) return;
    selectedFilter.value = index;
    expandedId.value = '';
    load();
  }

  void toggle(PartnerApplication application) => expandedId.value =
      expandedId.value == application.id ? '' : application.id;

  Future<void> approve(PartnerApplication application) => _decide(
    application,
    () => adminService.approvePartnerApplication(application.id),
    AdminStrings.applicationApproved(application.businessName),
  );

  Future<void> reject(PartnerApplication application) async {
    final reason = await _askReason();
    if (reason == null) return;
    await _decide(
      application,
      () => adminService.rejectPartnerApplication(
        application.id,
        reason: reason.isEmpty ? null : reason,
      ),
      AdminStrings.applicationRejected(application.businessName),
    );
  }

  Future<void> _decide(
    PartnerApplication application,
    Future<dynamic> Function() call,
    String done,
  ) async {
    if (busyId.value.isNotEmpty) return;
    busyId.value = application.id;
    try {
      await call();
      applications.removeWhere((item) => item.id == application.id);
      _snack(AdminStrings.doneTitle, done);
    } on ApiException catch (error) {
      // 409: another admin decided first. Reload to show where it stands.
      _snack(AdminStrings.errorTitle, error.message);
      if (error.statusCode == 409) await load();
    } finally {
      busyId.value = '';
    }
  }

  /// Empty string = rejected without a reason; null = cancelled.
  Future<String?> _askReason() => TextInputDialog.show(
    title: AdminStrings.rejectApplicationTitle,
    hintText: AdminStrings.rejectReasonHint,
    maxLength: 500,
    maxLines: 3,
    textCapitalization: TextCapitalization.sentences,
    confirmLabel: AdminStrings.reject,
    cancelLabel: AdminStrings.cancel,
  );

  /// Opens a partner's ID or licence inside the app. Documents are private
  /// ("doc:…" references): the bytes come from the admin-only endpoint and
  /// are shown from memory, never left in the phone's downloads or cache.
  Future<void> openDocument(String reference) async {
    try {
      final bytes = Uint8List.fromList(
        await TripLoader.during(
          () => Get.find<AdminService>().getPartnerDocument(reference),
        ),
      );
      final isPdf =
          bytes.length > 4 &&
          String.fromCharCodes(bytes.sublist(0, 5)) == '%PDF-';
      if (isPdf) {
        await _openPdf(bytes);
      } else {
        await Get.dialog<void>(_DocumentViewer(bytes: bytes));
      }
    } on ApiException catch (error) {
      _snack(AdminStrings.errorTitle, error.message);
    } catch (error) {
      Get.log('Document open failed: $error');
      _snack(AdminStrings.errorTitle, AdminStrings.documentOpenFailed);
    }
  }

  /// PDFs need a viewer app: a temporary copy, removed again a minute later.
  Future<void> _openPdf(Uint8List bytes) async {
    final folder = await getTemporaryDirectory();
    final file = File(
      '${folder.path}/partner-document-${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
    await file.writeAsBytes(bytes, flush: true);
    final result = await OpenFilex.open(file.path, type: 'application/pdf');
    if (result.type != ResultType.done) {
      _snack(AdminStrings.errorTitle, AdminStrings.documentOpenFailed);
    }
    Future<void>.delayed(const Duration(minutes: 1), () async {
      try {
        if (await file.exists()) await file.delete();
      } catch (_) {}
    });
  }

  void _snack(String title, String message) => Get.snackbar(
    title,
    message,
    duration: AdminDurations.snackbar,
    snackPosition: SnackPosition.BOTTOM,
  );
}

/// Full-screen, zoomable view of an ID or licence photo.
class _DocumentViewer extends StatelessWidget {
  const _DocumentViewer({required this.bytes});

  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              maxScale: 5,
              child: Center(
                child: Image.memory(
                  bytes,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => const Text(
                    AdminStrings.documentOpenFailed,
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                onPressed: () => Get.back(),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
