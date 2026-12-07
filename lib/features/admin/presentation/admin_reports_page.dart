import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/providers/auth_provider.dart';
import '../../report/models/report.dart';
import '../models/admin_dispute.dart';
import '../providers/admin_provider.dart';
import 'widgets/admin_ui_components.dart';

class AdminReportsPage extends ConsumerStatefulWidget {
  final int initialTabIndex;

  const AdminReportsPage({super.key, this.initialTabIndex = 0});

  @override
  ConsumerState<AdminReportsPage> createState() => _AdminReportsPageState();
}

class _AdminReportsPageState extends ConsumerState<AdminReportsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 1),
    );
  }

  @override
  void didUpdateWidget(covariant AdminReportsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTabIndex != widget.initialTabIndex) {
      final target = widget.initialTabIndex.clamp(0, 1);
      if (_tabController.index != target) {
        _tabController.animateTo(target);
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          color: AppColors.surface,
          child: TabBar(
            controller: _tabController,
            labelColor: AppColors.tagAdmin,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.tagAdmin,
            indicatorWeight: 2.5,
            tabs: const [
              Tab(text: 'Laporan'),
              Tab(text: 'Sengketa Transaksi'),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.border),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: const [_ReportsTab(), _DisputesTab()],
          ),
        ),
      ],
    );
  }
}

class _ReportsTab extends ConsumerStatefulWidget {
  const _ReportsTab();

  @override
  ConsumerState<_ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends ConsumerState<_ReportsTab> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'all';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Report> _filterReports(List<Report> reports) {
    final q = _searchQuery.trim().toLowerCase();
    return reports.where((r) {
      if (_selectedFilter != 'all' &&
          r.status.toLowerCase() != _selectedFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      return r.targetLabel.toLowerCase().contains(q) ||
          r.reason.toLowerCase().contains(q) ||
          (r.description ?? '').toLowerCase().contains(q) ||
          (r.productId ?? r.reportedUserId ?? '').toLowerCase().contains(q);
    }).toList();
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'resolved':
        return AppColors.success;
      case 'reviewed':
        return AppColors.tagAdmin;
      case 'dismissed':
        return AppColors.textSecondary;
      default:
        return AppColors.warning;
    }
  }

  @override
  Widget build(BuildContext context) {
    final reportsAsync = ref.watch(adminReportsProvider);
    final adminUser = ref.watch(currentUserProfileProvider).asData?.value;
    final adminId = adminUser?.id ?? '';

    return Column(
      children: [
        AdminFilterToolbar(
          searchController: _searchController,
          searchHint: 'Cari target laporan, alasan, atau keterangan...',
          onSearchChanged: (val) => setState(() => _searchQuery = val),
          onRefresh: () => ref.invalidate(adminReportsProvider),
          filters: [
            AdminFilterChip(
              label: 'Semua',
              selected: _selectedFilter == 'all',
              onSelected: () => setState(() => _selectedFilter = 'all'),
            ),
            AdminFilterChip(
              label: 'Pending',
              selected: _selectedFilter == 'pending',
              onSelected: () => setState(() => _selectedFilter = 'pending'),
            ),
            AdminFilterChip(
              label: 'Ditinjau',
              selected: _selectedFilter == 'reviewed',
              onSelected: () => setState(() => _selectedFilter = 'reviewed'),
            ),
            AdminFilterChip(
              label: 'Selesai',
              selected: _selectedFilter == 'resolved',
              onSelected: () => setState(() => _selectedFilter = 'resolved'),
            ),
            AdminFilterChip(
              label: 'Ditolak',
              selected: _selectedFilter == 'dismissed',
              onSelected: () => setState(() => _selectedFilter = 'dismissed'),
            ),
          ],
        ),
        Expanded(
          child: reportsAsync.when(
            data: (reports) {
              final filtered = _filterReports(reports);
              if (filtered.isEmpty) {
                return const EmptyView(
                  message: 'Tidak ada laporan dengan filter ini.',
                  icon: Icons.assignment_turned_in_outlined,
                );
              }

              return RefreshIndicator(
                color: AppColors.tagAdmin,
                onRefresh: () async => ref.invalidate(adminReportsProvider),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth >= 780) {
                      return _buildDesktopTable(context, filtered, adminId);
                    }
                    return _buildMobileList(context, filtered, adminId);
                  },
                ),
              );
            },
            loading: () => const LoadingView(message: 'Memuat laporan...'),
            error: (err, _) => ErrorView(
              message: err.toString(),
              onRetry: () => ref.invalidate(adminReportsProvider),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopTable(
    BuildContext context,
    List<Report> reports,
    String adminId,
  ) {
    final df = DateFormat('dd MMM yyyy, HH:mm', 'id_ID');
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      physics: const AlwaysScrollableScrollPhysics(),
      child: AdminPanel(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: DataTable(
                headingRowHeight: 44,
                dataRowMinHeight: 58,
                dataRowMaxHeight: 80,
                columnSpacing: 18,
                headingRowColor: WidgetStateProperty.all(
                  const Color(0xFFF7F8FA),
                ),
                columns: const [
                  DataColumn(
                    label: Text(
                      'Tipe',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Target & Keterangan',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Alasan',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Tanggal',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Status',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Aksi',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
                rows: reports.map((report) {
                  final targetTitle = report.targetLabel.isNotEmpty
                      ? report.targetLabel
                      : 'ID: ${report.productId ?? report.reportedUserId ?? '-'}';
                  return DataRow(
                    cells: [
                      DataCell(
                        AdminStatusBadge(
                          label: report.targetType == 'product'
                              ? 'PRODUK'
                              : 'PENGGUNA',
                          color: AppColors.textPrimary,
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 240,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                targetTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              if (report.description != null &&
                                  report.description!.isNotEmpty)
                                Text(
                                  report.description!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              if (report.resolutionNote != null &&
                                  report.resolutionNote!.isNotEmpty)
                                Text(
                                  'Catatan: ${report.resolutionNote}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontStyle: FontStyle.italic,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          report.reason,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                      DataCell(
                        Text(
                          df.format(report.createdAt),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      DataCell(
                        AdminStatusBadge(
                          label: report.status.toUpperCase(),
                          color: _statusColor(report.status),
                        ),
                      ),
                      DataCell(_buildActions(context, report, adminId)),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileList(
    BuildContext context,
    List<Report> reports,
    String adminId,
  ) {
    final df = DateFormat('dd MMM yyyy, HH:mm', 'id_ID');
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: reports.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final report = reports[index];
        return AdminPanel(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AdminStatusBadge(
                    label: report.targetType == 'product'
                        ? 'PRODUK'
                        : 'PENGGUNA',
                    color: AppColors.textPrimary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      report.reason,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.warning,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  AdminStatusBadge(
                    label: report.status.toUpperCase(),
                    color: _statusColor(report.status),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                report.targetLabel.isNotEmpty
                    ? report.targetLabel
                    : 'ID Target: ${report.productId ?? report.reportedUserId}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
              if (report.description != null &&
                  report.description!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  report.description!,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                'Dilaporkan: ${df.format(report.createdAt)}',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textMuted,
                ),
              ),
              if (report.resolutionNote != null &&
                  report.resolutionNote!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Catatan: ${report.resolutionNote}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              const Divider(height: 16, color: AppColors.borderLight),
              _buildActions(context, report, adminId),
            ],
          ),
        );
      },
    );
  }

  Widget _buildActions(BuildContext context, Report report, String adminId) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        if (report.productId != null)
          OutlinedButton(
            onPressed: () => context.push('/product/${report.productId}'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 32),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              side: const BorderSide(color: AppColors.border),
              foregroundColor: AppColors.textPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            child: const Text('Lihat Produk', style: TextStyle(fontSize: 12)),
          ),
        if (report.status == 'pending' || report.status == 'reviewed') ...[
          FilledButton(
            onPressed: () => _showResolveDialog(context, report, adminId),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.success,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 32),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            child: const Text('Selesaikan', style: TextStyle(fontSize: 12)),
          ),
          OutlinedButton(
            onPressed: () => _dismissReport(context, report, adminId),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 32),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.error),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            child: const Text('Abaikan', style: TextStyle(fontSize: 12)),
          ),
        ],
      ],
    );
  }

  Future<void> _showResolveDialog(
    BuildContext context,
    Report report,
    String adminId,
  ) async {
    final noteController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Selesaikan Laporan'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Masukkan catatan tindakan penyelesaian yang diambil:',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: AppSizes.paddingM),
              TextFormField(
                controller: noteController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Catatan Penyelesaian (Wajib)',
                  hintText: 'Misal: Produk telah ditangguhkan sesuai laporan',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Catatan penyelesaian wajib diisi.'
                    : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.tagAdmin,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx, true);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    final note = noteController.text.trim();
    Future.delayed(const Duration(milliseconds: 350), noteController.dispose);

    if (confirmed == true) {
      await ref
          .read(adminControllerProvider.notifier)
          .resolveReport(
            reportId: report.id,
            newStatus: 'resolved',
            resolutionNote: note,
            adminId: adminId,
          );
      final actionState = ref.read(adminControllerProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              actionState.hasError
                  ? actionState.error.toString()
                  : 'Laporan berhasil diselesaikan.',
            ),
            backgroundColor: actionState.hasError
                ? AppColors.error
                : AppColors.success,
          ),
        );
      }
    }
  }

  Future<void> _dismissReport(
    BuildContext context,
    Report report,
    String adminId,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Abaikan Laporan?'),
        content: const Text(
          'Laporan ini akan ditandai sebagai ditolak/diabaikan karena tidak melanggar ketentuan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Abaikan'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ref
          .read(adminControllerProvider.notifier)
          .resolveReport(
            reportId: report.id,
            newStatus: 'dismissed',
            resolutionNote: 'Laporan ditolak setelah peninjauan admin',
            adminId: adminId,
          );
      final actionState = ref.read(adminControllerProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              actionState.hasError
                  ? actionState.error.toString()
                  : 'Laporan telah diabaikan.',
            ),
            backgroundColor: actionState.hasError
                ? AppColors.error
                : AppColors.success,
          ),
        );
      }
    }
  }
}

class _DisputesTab extends ConsumerStatefulWidget {
  const _DisputesTab();

  @override
  ConsumerState<_DisputesTab> createState() => _DisputesTabState();
}

class _DisputesTabState extends ConsumerState<_DisputesTab> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _statusFilter = 'all'; // 'all' | 'open' | 'resolved'

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openEvidenceReview(
    BuildContext context,
    AdminDispute dispute,
  ) async {
    final repo = ref.read(adminRepositoryProvider);
    final evidenceFuture = repo.getOrderEvidenceForAdmin(dispute.orderId);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.92,
        minChildSize: 0.45,
        builder: (ctx, scrollController) => FutureBuilder<AdminOrderEvidence>(
          future: evidenceFuture,
          builder: (ctx, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const LoadingView(
                message: 'Memuat bukti pembayaran & pengiriman...',
              );
            }
            if (snap.hasError) {
              return ErrorView(message: snap.error.toString());
            }
            if (!snap.hasData) {
              return const EmptyView(
                message: 'Bukti transaksi tidak ditemukan.',
              );
            }
            final evidence = snap.data!;
            return ListView(
              controller: scrollController,
              padding: const EdgeInsets.all(AppSizes.s16),
              children: [
                Text(
                  'Tinjau Bukti • ${dispute.orderNumber}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${dispute.productTitle} • ${CurrencyFormatter.format(dispute.totalAmount)}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const Divider(height: 24),
                const Text(
                  'Bukti Pembayaran',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const SizedBox(height: 8),
                if (evidence.paymentProofUrl == null)
                  const Text(
                    'Belum ada bukti pembayaran yang diunggah.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  )
                else ...[
                  Text(
                    'Status: ${(evidence.paymentStatus ?? '-').toUpperCase()} • Nominal: ${CurrencyFormatter.format(evidence.paymentPaidAmount ?? 0)}',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  if (evidence.paymentNotes != null &&
                      evidence.paymentNotes!.isNotEmpty)
                    Text(
                      'Catatan Pembeli: ${evidence.paymentNotes}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: CachedNetworkImage(
                      imageUrl: evidence.paymentProofUrl!,
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],
                const Divider(height: 24),
                const Text(
                  'Bukti Pengiriman & Resi',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const SizedBox(height: 8),
                if (evidence.courier == null &&
                    evidence.shipmentEvidence.isEmpty)
                  const Text(
                    'Belum ada data atau foto bukti pengiriman.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  )
                else ...[
                  Text(
                    'Ekspedisi: ${evidence.courier ?? '-'} • Resi: ${evidence.trackingNumber ?? '-'}',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  if (evidence.shipmentEvidence.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: evidence.shipmentEvidence
                          .map(
                            (e) => Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: CachedNetworkImage(
                                    imageUrl: e.url,
                                    width: 84,
                                    height: 84,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  e.stage,
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ],
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
                const Divider(height: 24),
                const Text(
                  'Bukti Komplain Sengketa',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const SizedBox(height: 8),
                if (evidence.disputeEvidenceUrls.isEmpty)
                  const Text(
                    'Pembeli tidak melampirkan foto tambahan pada sengketa.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: evidence.disputeEvidenceUrls
                        .map(
                          (url) => ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: CachedNetworkImage(
                              imageUrl: url,
                              width: 84,
                              height: 84,
                              fit: BoxFit.cover,
                            ),
                          ),
                        )
                        .toList(),
                  ),
                if (evidence.manualRefundStatus != 'none') ...[
                  const Divider(height: 24),
                  const Text(
                    'Pengembalian Dana Manual',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  if (evidence.manualRefundStatus == 'pending')
                    const Text(
                      'Menunggu konfirmasi & bukti transfer pengembalian dana manual dari penjual.',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.warning,
                      ),
                    )
                  else ...[
                    const Text(
                      'Bukti transfer pengembalian dana manual terkonfirmasi.',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.success,
                      ),
                    ),
                    if (evidence.manualRefundNote != null &&
                        evidence.manualRefundNote!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Catatan: ${evidence.manualRefundNote}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    if (evidence.manualRefundProofUrl != null) ...[
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(
                          imageUrl: evidence.manualRefundProofUrl!,
                          height: 160,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ],
                  ],
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _resolve(
    BuildContext context,
    AdminDispute dispute,
    String decision,
  ) async {
    final noteController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          decision == 'resolved_refund'
              ? 'Batalkan Transaksi (Menangkan Pembeli)'
              : 'Selesaikan Transaksi (Menangkan Penjual)',
        ),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: noteController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Catatan Keputusan Admin (Wajib)',
              border: OutlineInputBorder(),
            ),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Catatan keputusan wajib diisi.'
                : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx, true);
            },
            child: const Text('Simpan Keputusan'),
          ),
        ],
      ),
    );

    final note = noteController.text.trim();
    Future.delayed(const Duration(milliseconds: 350), noteController.dispose);

    if (ok == true) {
      await ref
          .read(adminControllerProvider.notifier)
          .resolveDispute(
            disputeId: dispute.id,
            decision: decision,
            note: note,
          );
      final actionState = ref.read(adminControllerProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              actionState.hasError
                  ? actionState.error.toString()
                  : 'Keputusan sengketa berhasil disimpan.',
            ),
            backgroundColor: actionState.hasError
                ? AppColors.error
                : AppColors.success,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final disputesAsync = ref.watch(adminDisputesProvider);

    return Column(
      children: [
        AdminFilterToolbar(
          searchController: _searchController,
          searchHint:
              'Cari nomor pesanan, kategori, atau deskripsi sengketa...',
          onSearchChanged: (val) => setState(() => _searchQuery = val),
          onRefresh: () => ref.invalidate(adminDisputesProvider),
          filters: [
            AdminFilterChip(
              label: 'Semua',
              selected: _statusFilter == 'all',
              onSelected: () => setState(() => _statusFilter = 'all'),
            ),
            AdminFilterChip(
              label: 'Terbuka',
              selected: _statusFilter == 'open',
              onSelected: () => setState(() => _statusFilter = 'open'),
            ),
            AdminFilterChip(
              label: 'Selesai',
              selected: _statusFilter == 'resolved',
              onSelected: () => setState(() => _statusFilter = 'resolved'),
            ),
          ],
        ),
        Expanded(
          child: disputesAsync.when(
            loading: () =>
                const LoadingView(message: 'Memuat daftar sengketa...'),
            error: (e, _) => ErrorView(
              message: e.toString(),
              onRetry: () => ref.invalidate(adminDisputesProvider),
            ),
            data: (list) {
              final q = _searchQuery.trim().toLowerCase();
              final filtered = list.where((d) {
                if (_statusFilter == 'open' && !d.isOpen) return false;
                if (_statusFilter == 'resolved' && d.isOpen) return false;
                if (q.isEmpty) return true;
                return d.orderNumber.toLowerCase().contains(q) ||
                    d.productTitle.toLowerCase().contains(q) ||
                    d.category.toLowerCase().contains(q) ||
                    d.description.toLowerCase().contains(q);
              }).toList();

              if (filtered.isEmpty) {
                return const EmptyView(
                  message: 'Tidak ada sengketa transaksi dengan filter ini.',
                  icon: Icons.gavel_outlined,
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(14),
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, idx) {
                  final d = filtered[idx];
                  return AdminPanel(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${d.orderNumber} • ${d.category}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            AdminStatusBadge(
                              label: d.isOpen
                                  ? 'TERBUKA'
                                  : (d.isCancelledDecision
                                        ? 'DIBATALKAN'
                                        : (d.status == 'rejected'
                                              ? 'DITOLAK'
                                              : 'SELESAI')),
                              color: d.isOpen
                                  ? AppColors.error
                                  : (d.isCancelledDecision
                                        ? AppColors.warning
                                        : (d.status == 'rejected'
                                              ? AppColors.textSecondary
                                              : AppColors.success)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${d.productTitle} • ${CurrencyFormatter.format(d.totalAmount)}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(d.description),
                        if (d.adminDecision != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Keputusan: ${d.adminDecision}',
                            style: const TextStyle(
                              fontStyle: FontStyle.italic,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                        if (d.needsManualRefund) ...[
                          const SizedBox(height: 6),
                          const Text(
                            'Pengembalian Dana Manual: Menunggu bukti transfer dari penjual.',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.warning,
                            ),
                          ),
                        ],
                        if (d.isManualRefundConfirmed) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Pengembalian Dana Manual: Terkonfirmasi${d.manualRefundNote != null ? ' (${d.manualRefundNote})' : ''}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.success,
                            ),
                          ),
                        ],
                        const Divider(height: 18),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _openEvidenceReview(context, d),
                              icon: const Icon(
                                Icons.fact_check_outlined,
                                size: 16,
                              ),
                              label: const Text('Tinjau Bukti'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  context.push('/orders/${d.orderId}'),
                              icon: const Icon(
                                Icons.visibility_outlined,
                                size: 16,
                              ),
                              label: const Text('Detail Transaksi'),
                            ),
                            if (d.isOpen) ...[
                              FilledButton(
                                onPressed: () =>
                                    _resolve(context, d, 'resolved_refund'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.error,
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('Batalkan Transaksi'),
                              ),
                              FilledButton(
                                onPressed: () =>
                                    _resolve(context, d, 'resolved_release'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.success,
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('Selesaikan Transaksi'),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
