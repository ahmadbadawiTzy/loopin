# Konfigurasi Eksternal Marketplace Loopin (Payment Gateway & Ekspedisi)

Dokumen ini menjelaskan konfigurasi environment secrets di Supabase Edge Functions untuk mengaktifkan integrasi eksternal pada alur transaksi C2C Loopin.

## 1. Payment Gateway (`create-payment` & `payment-webhook`)

Adapter Edge Function berada di:
- `supabase/functions/create-payment/index.ts`
- `supabase/functions/payment-webhook/index.ts`

### Secrets yang Diperlukan (Supabase Edge Function Secrets)
Pilih salah satu provider:

**Opsi A — Midtrans:**
- `PAYMENT_GATEWAY_PROVIDER=midtrans`
- `MIDTRANS_SERVER_KEY=<Server Key Midtrans>`
- `MIDTRANS_IS_PROD=false` (`true` untuk produksi)

**Opsi B — Xendit:**
- `PAYMENT_GATEWAY_PROVIDER=xendit`
- `XENDIT_SECRET_KEY=<Secret Key Xendit>`
- `XENDIT_CALLBACK_TOKEN=<Callback Verification Token Xendit>`

### URL Webhook
Arahkan webhook Midtrans/Xendit ke:
`https://jgstolvsgjriamhffazx.supabase.co/functions/v1/payment-webhook`

Verifikasi pembayaran hanya diproses setelah signature/callback token tervalidasi, lalu memanggil RPC `public.process_payment_webhook` secara idempoten.

## 2. Ekspedisi & Tracking Kurir
- Saat ini input ekspedisi (`JNE`, `J&T`, `SiCepat`, `AnterAja`), nomor resi, dan 3 foto bukti pengemasan disimpan ke `public.shipments` dan `public.shipment_evidence` (private bucket `evidence`).
- Jika ingin melakukan sinkronisasi status tracking otomatis dari API kurir pihak ketiga (misalnya Biteship atau RajaOngkir), tambahkan Edge Function adapter baru dengan secret `BITESHIP_API_KEY` atau `RAJAONGKIR_API_KEY` dan panggil `public.mark_order_delivered` saat status kurir mencapai `delivered`.
