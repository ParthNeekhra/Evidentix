import { supabase } from '@/services/supabaseClient';

function requireSupabase() {
  if (!supabase) {
    throw new Error('Supabase is not configured. Set VITE_SUPABASE_URL and VITE_SUPABASE_PUBLISHABLE_KEY.');
  }
  return supabase;
}

export async function listShipments() {
  const { data, error } = await requireSupabase()
    .from('shipments')
    .select('*, shipment_items(*)')
    .order('created_at', { ascending: false });
  if (error) throw error;
  return data;
}

export async function createShipment(shipment) {
  const { data, error } = await requireSupabase().functions.invoke('create-shipment', {
    body: shipment,
  });
  if (error) throw error;
  return data.shipment;
}

export async function createConnectionInvitation() {
  const { data, error } = await requireSupabase().rpc('create_connection_invitation');
  if (error) throw error;
  return data;
}

export async function acceptConnectionInvitation(code) {
  const { data, error } = await requireSupabase().rpc('accept_connection_invitation', {
    invitation_code: code,
  });
  if (error) throw error;
  return data;
}
