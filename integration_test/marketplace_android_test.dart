import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:loopin/app.dart';
import 'package:loopin/core/router/app_router.dart';
import 'package:loopin/features/auth/providers/auth_provider.dart';
import 'package:loopin/features/catalog/models/product.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FixturePicker extends ImagePickerPlatform {
  _FixturePicker(this.path);

  final String path;

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async => XFile(path);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Android manual transactions and Admin actions against local Supabase',
    (tester) async {
      const key = String.fromEnvironment('LOOPIN_TEST_PUBLISHABLE_KEY');
      expect(key, isNotEmpty);
      const api = 'http://127.0.0.1:55321';
      await initializeDateFormatting('id_ID');
      await Supabase.initialize(url: api, publishableKey: key);
      final client = Supabase.instance.client;
      final dir = await Directory.systemTemp.createTemp('loopin-ui-');
      final proof = await File('${dir.path}/proof.png').writeAsBytes(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAgAAAAICAIAAABLbSncAAAAEUlEQVR4nGP4oFCAFTEMLQkAovNgAdt99jYAAAAASUVORK5CYII=',
        ),
      );
      final originalPicker = ImagePickerPlatform.instance;
      ImagePickerPlatform.instance = _FixturePicker(proof.path);
      addTearDown(() async {
        ImagePickerPlatform.instance = originalPicker;
        await dir.delete(recursive: true);
      });

      // The local fixture omits the Realtime service. Profile reads still use real REST.
      final container = ProviderContainer(
        overrides: [
          currentUserProfileProvider.overrideWith((ref) async* {
            final user = ref.watch(authStateProvider).asData?.value;
            yield user == null
                ? null
                : await ref
                      .read(authRepositoryProvider)
                      .getUserProfile(user.uid);
          }),
        ],
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
      });
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const LoopinApp(),
        ),
      );
      final router = container.read(routerProvider);
      await tester.pump(const Duration(seconds: 2));

      Future<void> waitFor(Finder finder) async {
        for (var i = 0; i < 100; i++) {
          await tester.pump(const Duration(milliseconds: 100));
          if (finder.evaluate().isNotEmpty) return;
        }
        expect(finder, findsWidgets);
      }

      Future<void> tap(String label, {bool scroll = false}) async {
        final matches = find.text(label);
        for (var i = 0; i < 20 && matches.evaluate().isEmpty; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        if (scroll && matches.evaluate().isEmpty) {
          final vertical = find.byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          );
          if (vertical.evaluate().isNotEmpty) {
            await tester.scrollUntilVisible(
              matches,
              250,
              scrollable: vertical.first,
            );
          }
        }
        await waitFor(matches);
        await tester.ensureVisible(matches.last);
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump();
        await tester.tap(matches.last);
        await tester.pump();
      }

      Future<void> enter(Finder field, String value) async {
        await waitFor(field);
        await tester.ensureVisible(field);
        await tester.enterText(field, value);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump();
      }

      Future<void> actor(String actor) async {
        if (client.auth.currentUser != null) await client.auth.signOut();
        await client.auth.signInWithPassword(
          email: 'ui-$actor@example.test',
          password: 'Loopin-local-ui-31!',
        );
        final scaff = find.byType(Scaffold);
        if (scaff.evaluate().isNotEmpty) {
          ScaffoldMessenger.maybeOf(tester.element(scaff.first))
              ?.clearSnackBars();
        }
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump();
      }

      Future<void> status(String orderId, String expected) async {
        for (var i = 0; i < 30; i++) {
          await tester.pump(const Duration(milliseconds: 100));
          final order = await client
              .from('orders')
              .select('status')
              .eq('id', orderId)
              .single();
          if (order['status'] == expected) return;
        }
        fail('Pesanan harus mencapai $expected');
      }

      const productId = '10000000-0000-0000-0000-000000000001';
      const disputeProductId = '10000000-0000-0000-0000-000000000002';
      await actor('admin');
      router.go('/admin/products');
      await tap('Setujui', scroll: true);
      await tap('Setujui');
      await waitFor(find.text('Status produk berhasil diubah ke approved.'));
      final approved = await client
          .from('products')
          .select('moderation_status')
          .eq('id', productId)
          .single();
      expect(approved['moderation_status'], 'approved');
      debugPrint('Admin moderation verified');

      Future<String> buy(String id) async {
        await actor('customer');
        final row = await client
            .from('products')
            .select()
            .eq('id', id)
            .single();
        router.go('/checkout', extra: [Product.fromMap(id, row)]);
        await waitFor(find.text('Alamat Pengiriman Lengkap'));
        final fields = find.byType(TextFormField);
        await enter(fields.at(0), 'Pembeli Uji');
        await enter(fields.at(1), '081234567890');
        await enter(fields.at(2), 'Jalan Loopin No. 8');
        await tap('Buat Pesanan & Bayar', scroll: true);
        await waitFor(find.text('Pembayaran Manual'));
        final order = await client
            .from('orders')
            .select('id')
            .eq('product_id', id)
            .single();
        final orderId = order['id'] as String;
        await tap('Pilih Foto / Screenshot Bukti Transfer *', scroll: true);
        await waitFor(find.text('Foto Bukti Dipilih (Ketuk untuk ganti)'));
        await tap('Kirim Bukti Pembayaran', scroll: true);
        await status(orderId, 'waiting_confirmation');
        debugPrint('Customer checkout and proof verified');

        await actor('seller');
        router.go('/seller/payment-verifications');
        await tap('Konfirmasi Lunas', scroll: true);
        await status(orderId, 'processing');
        debugPrint('Seller payment verification verified');
        return orderId;
      }

      final orderId = await buy(productId);
      router.go('/orders/$orderId');
      await tap('Kemas, Isi Resi & Kirim Barang', scroll: true);
      await enter(find.byType(TextFormField).first, 'JNE123456');
      await tap('1. Foto Barang Sebelum Dikemas', scroll: true);
      await tap('2. Foto Paket Sudah Dikemas', scroll: true);
      await tap('3. Foto Label Pengiriman / Resi', scroll: true);
      await tap('Simpan Resi & Kirim Pesanan', scroll: true);
      await status(orderId, 'shipped');
      await actor('customer');
      router.go('/orders/$orderId');
      await tap('Konfirmasi Barang Diterima', scroll: true);
      await status(orderId, 'completed');
      debugPrint('Shipment and delivery verified');

      final disputed = await buy(disputeProductId);
      await actor('customer');
      router.go('/orders/$disputed');
      await tap('Laporkan Masalah', scroll: true);
      await enter(
        find.byType(TextFormField).last,
        'Barang tidak sesuai deskripsi.',
      );
      await tap('Kirim Komplain');
      await status(disputed, 'disputed');
      await actor('admin');
      router.go('/admin/disputes');
      await tap('Batalkan Transaksi', scroll: true);
      await enter(find.byType(TextFormField).last, 'Sengketa uji diterima.');
      await tap('Simpan Keputusan');
      await status(disputed, 'cancelled');
      debugPrint('Dispute resolution verified');

      router.go('/admin/categories');
      await tap('Tambah');
      var inputs = find.byType(TextFormField);
      await enter(inputs.at(0), 'Kategori Android');
      await enter(inputs.at(1), 'kategori-android');
      await tap('Simpan');
      await waitFor(find.text('Kategori Android'));

      router.go('/admin/users');
      await enter(find.byType(TextField).first, 'UI reported');
      await tap('Tangguhkan Akun', scroll: true);
      await enter(find.byType(TextFormField).last, 'Penangguhan uji Android');
      await tap('Tangguhkan');
      await waitFor(find.text('Aktifkan Akun'));

      router.go('/admin/reports');
      await tap('Selesaikan', scroll: true);
      await enter(find.byType(TextFormField).last, 'Laporan uji selesai');
      await tap('Simpan');
      await waitFor(find.text('Laporan berhasil diselesaikan.'));
    },
    timeout: const Timeout(Duration(minutes: 6)),
  );
}
