import { createClient } from 'npm:@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

function jsonResponse(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

Deno.serve(async (request: Request) => {
  if (request.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }
  if (request.method !== 'POST') {
    return jsonResponse({ error: 'Method not allowed' }, 405);
  }

  const authorization = request.headers.get('Authorization');
  const supabaseUrl = Deno.env.get('SUPABASE_URL');
  const supabaseAnonKey = Deno.env.get('SUPABASE_ANON_KEY');
  if (!authorization || !supabaseUrl || !supabaseAnonKey) {
    return jsonResponse({ error: 'Authenticated Supabase configuration is required' }, 401);
  }

  let payload: Record<string, unknown>;
  try {
    payload = await request.json();
  } catch {
    return jsonResponse({ error: 'Request body must be valid JSON' }, 400);
  }

  const items = payload.items;
  if (
    typeof payload.connectionId !== 'string' ||
    typeof payload.invoiceNumber !== 'string' ||
    !payload.invoiceNumber.trim() ||
    typeof payload.dispatchDate !== 'string' ||
    !Array.isArray(items) ||
    items.length < 1 ||
    items.length > 500
  ) {
    return jsonResponse({ error: 'Invalid shipment details or item list' }, 400);
  }

  for (const item of items) {
    if (
      !item ||
      typeof item.product_name !== 'string' ||
      !item.product_name.trim() ||
      typeof item.sku !== 'string' ||
      !item.sku.trim() ||
      !Number.isInteger(item.dispatched_qty) ||
      item.dispatched_qty <= 0 ||
      (item.unit_price != null &&
        (typeof item.unit_price !== 'number' ||
          !Number.isFinite(item.unit_price) ||
          item.unit_price < 0))
    ) {
      return jsonResponse({ error: 'One or more shipment items are invalid' }, 400);
    }
  }

  const supabase = createClient(supabaseUrl, supabaseAnonKey, {
    global: { headers: { Authorization: authorization } },
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const { data: userData, error: authError } = await supabase.auth.getUser();
  if (authError || !userData.user) {
    return jsonResponse({ error: 'A valid signed-in user is required' }, 401);
  }

  const { data, error } = await supabase.rpc('create_shipment_with_items', {
    p_connection_id: payload.connectionId,
    p_invoice_number: payload.invoiceNumber,
    p_dispatch_date: payload.dispatchDate,
    p_expected_delivery_date: payload.expectedDeliveryDate || null,
    p_notes: typeof payload.notes === 'string' ? payload.notes : null,
    p_items: items,
  });

  if (error) {
    console.error('create_shipment_with_items failed:', error.message);
    return jsonResponse({ error: error.message }, 400);
  }

  return jsonResponse({ shipment: data }, 201);
});
