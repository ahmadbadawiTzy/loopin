import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.120.0';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

function jsonResponse(body: Record<string, unknown>, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

async function listAndRemovePaths(
  admin: Pick<ReturnType<typeof createClient>, 'storage'>,
  bucket: string,
  userId: string,
  extraPaths: string[] = [],
) {
  const { data: files, error: listError } = await admin.storage
    .from(bucket)
    .list(userId, { limit: 1000 });

  if (listError) {
    throw new Error(`storage_list_failed:${bucket}:${listError.message}`);
  }

  const pathSet = new Set<string>();
  for (const f of files ?? []) {
    if (f.name && !f.name.endsWith('/')) {
      pathSet.add(`${userId}/${f.name}`);
    }
  }
  for (const p of extraPaths) {
    const trimmed = p.trim();
    if (trimmed.startsWith(`${userId}/`)) {
      pathSet.add(trimmed);
    }
  }

  const paths = Array.from(pathSet);
  if (paths.length === 0) return 0;

  const { error: removeError } = await admin.storage.from(bucket).remove(paths);
  if (removeError) {
    throw new Error(`storage_remove_failed:${bucket}:${removeError.message}`);
  }

  return paths.length;
}

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }
  if (req.method !== 'POST') {
    return jsonResponse({ code: 'method_not_allowed', message: 'Method not allowed' }, 405);
  }

  const supabaseUrl = Deno.env.get('SUPABASE_URL');
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY');
  const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');

  if (!supabaseUrl || !anonKey || !serviceRoleKey) {
    return jsonResponse({ code: 'server_misconfigured', message: 'Konfigurasi server belum lengkap.' }, 500);
  }

  const authHeader = req.headers.get('Authorization');
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return jsonResponse({ code: 'unauthorized', message: 'Sesi autentikasi tidak valid.' }, 401);
  }

  // Verify caller identity strictly from JWT, never from client payload
  const userClient = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: authHeader } },
    auth: { persistSession: false },
  });

  const { data: userData, error: userError } = await userClient.auth.getUser();
  if (userError || !userData.user) {
    return jsonResponse({ code: 'unauthorized', message: 'Sesi Anda telah berakhir. Silakan masuk ulang.' }, 401);
  }

  const userId = userData.user.id;
  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false },
  });

  const { data: existingReq, error: requestReadError } = await admin
    .from('account_deletion_requests')
    .select('status, retry_count')
    .eq('user_id', userId)
    .maybeSingle();

  if (requestReadError) {
    return jsonResponse({ code: 'deletion_failed', message: 'Status penghapusan gagal dibaca.' }, 500);
  }

  if (existingReq?.status === 'completed') {
    return jsonResponse({ status: 'completed', message: 'Akun sudah dihapus.' }, 200);
  }

  const nextRetry = existingReq ? (existingReq.retry_count ?? 0) + 1 : 0;

  const { error: requestWriteError } = await admin.from('account_deletion_requests').upsert(
    {
      user_id: userId,
      status: 'processing',
      step: 'preflight',
      last_error: null,
      retry_count: nextRetry,
      updated_at: new Date().toISOString(),
    },
    { onConflict: 'user_id' },
  );

  if (requestWriteError) {
    return jsonResponse({ code: 'deletion_failed', message: 'Permintaan penghapusan gagal disimpan.' }, 500);
  }

  try {
    // 1. Preflight check for active (non-final) orders
    const { count: activeOrdersCount, error: ordersErr } = await admin
      .from('orders')
      .select('id', { count: 'exact', head: true })
      .or(`buyer_id.eq.${userId},seller_id.eq.${userId}`)
      .not('status', 'in', '("completed","cancelled")');

    if (ordersErr) {
      throw new Error(`preflight_orders_failed:${ordersErr.message}`);
    }

    if ((activeOrdersCount ?? 0) > 0) {
      await admin
        .from('account_deletion_requests')
        .update({
          status: 'blocked_active_orders',
          step: 'preflight',
          last_error: 'active_orders_exist',
          updated_at: new Date().toISOString(),
        })
        .eq('user_id', userId);

      return jsonResponse(
        {
          code: 'active_orders_exist',
          message:
            'Akun tidak dapat dihapus saat masih ada pesanan yang menunggu konfirmasi. Selesaikan atau batalkan pesanan terlebih dahulu.',
        },
        409,
      );
    }

    // 2. Collect explicit storage paths from profile & product_images before DB cleanup
    await admin
      .from('account_deletion_requests')
      .update({ step: 'storage_cleanup', updated_at: new Date().toISOString() })
      .eq('user_id', userId);

    const { data: profileRow, error: profileError } = await admin
      .from('profiles')
      .select('avatar_url')
      .eq('id', userId)
      .maybeSingle();

    if (profileError) throw profileError;

    const avatarExtras: string[] = [];
    const avatarUrl = profileRow?.avatar_url as string | null | undefined;
    if (avatarUrl && avatarUrl.includes('/avatars/')) {
      const pathPart = avatarUrl.split('/avatars/').at(-1)?.split('?')[0];
      if (pathPart) avatarExtras.push(pathPart);
    }

    const { data: userProducts, error: productsError } = await admin
      .from('products')
      .select('id')
      .eq('seller_id', userId);

    if (productsError) throw productsError;

    const productIds = (userProducts ?? []).map((p) => p.id as string);
    const productExtras: string[] = [];
    if (productIds.length > 0) {
      const { data: imgRows, error: imagesError } = await admin
        .from('product_images')
        .select('storage_path')
        .in('product_id', productIds);
      if (imagesError) throw imagesError;
      for (const row of imgRows ?? []) {
        if (typeof row.storage_path === 'string') {
          productExtras.push(row.storage_path);
        }
      }
    }

    const removedAvatars = await listAndRemovePaths(admin, 'avatars', userId, avatarExtras);
    const removedProducts = await listAndRemovePaths(admin, 'products', userId, productExtras);

    // 3. Atomic DB cleanup & finalized order anonymization
    await admin
      .from('account_deletion_requests')
      .update({ step: 'db_cleanup', updated_at: new Date().toISOString() })
      .eq('user_id', userId);

    const { data: dbSummary, error: dbErr } = await admin.rpc(
      'execute_account_deletion_db_cleanup',
      { p_user_id: userId },
    );

    if (dbErr) {
      throw new Error(`db_cleanup_failed:${dbErr.message}`);
    }

    // 4. Delete Supabase Auth user
    await admin
      .from('account_deletion_requests')
      .update({ step: 'auth_delete', updated_at: new Date().toISOString() })
      .eq('user_id', userId);

    const { error: deleteAuthErr } = await admin.auth.admin.deleteUser(userId);
    if (deleteAuthErr) {
      throw new Error(`auth_delete_failed:${deleteAuthErr.message}`);
    }

    // 5. Mark completed
    await admin
      .from('account_deletion_requests')
      .update({
        status: 'completed',
        step: 'completed',
        last_error: null,
        completed_at: new Date().toISOString(),
        updated_at: new Date().toISOString(),
      })
      .eq('user_id', userId);

    return jsonResponse({
      status: 'completed',
      message: 'Akun dan data pribadi Anda telah dihapus secara permanen.',
      summary: {
        removed_avatars: removedAvatars,
        removed_product_files: removedProducts,
        db: dbSummary,
      },
    });
  } catch (err) {
    const message = err instanceof Error ? err.message : String(err);
    await admin
      .from('account_deletion_requests')
      .update({
        status: 'failed',
        last_error: message.slice(0, 500),
        updated_at: new Date().toISOString(),
      })
      .eq('user_id', userId);

    return jsonResponse(
      {
        code: 'deletion_failed',
        message: 'Penghapusan akun gagal diproses. Silakan coba lagi beberapa saat lagi.',
      },
      500,
    );
  }
});
