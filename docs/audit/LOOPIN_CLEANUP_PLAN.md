# Loopin System Cleanup & Simplification Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:test-driven-development and verification-before-completion.

**Goal:** Menyederhanakan Loopin ke 1 alur transaksi manual dengan 7 status inti (`waiting_payment`, `waiting_confirmation`, `processing`, `shipped`, `completed`, `cancelled`, `disputed`), menghapus kode legacy COD/gateway/wallet/payout yang tidak diperlukan, dan merapikan panel Buyer, Seller, serta Admin.

## Tasks
1. **Update TDD Tests (`order_marketplace_test.dart`, `manual_payment_test.dart`)** untuk 7 status transaksi sederhana (RED -> GREEN).
2. **Hapus Dead Files & Edge Functions Gateway:** `create-payment/`, `payment-webhook/`, `order_confirmation_sheet.dart`.
3. **Bersihkan Core & Order (`app_constants.dart`, `order.dart`, `app_badge.dart`, `order_repository.dart`, `order_provider.dart`, `order_detail_page.dart`, `payment_page.dart`).**
4. **Bersihkan Seller & Routing (`seller_repository.dart`, `seller_pages.dart`, `route_names.dart`, `app_router.dart`).**
5. **Bersihkan Panel Admin (`admin_shell.dart`, `admin_transactions_pages.dart`, `admin_dashboard_page.dart`, `admin_repository.dart`, `admin_provider.dart`, `admin_logs_page.dart`).**
6. **Perbaikan Buyer UX & Legal (`explore_page.dart`, `product_detail_page.dart`, `legal_page.dart`).**
7. **Verifikasi Akhir (`dart format`, `dart analyze`, `flutter test`, build APK check) & Laporan (`docs/audit/LOOPIN_SYSTEM_CLEANUP.md`).**
