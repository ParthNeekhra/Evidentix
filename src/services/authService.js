import { supabase } from '@/services/supabaseClient';

function requireSupabase() {
  if (!supabase) {
    throw new Error('Supabase is not configured. Set VITE_SUPABASE_URL and VITE_SUPABASE_PUBLISHABLE_KEY.');
  }
  return supabase;
}

export async function signUp({
  email,
  password,
  fullName,
  companyName,
  phone,
  businessAddress,
  role,
}) {
  const client = requireSupabase();
  if (
    !email?.trim() ||
    !password ||
    !fullName?.trim() ||
    !companyName?.trim() ||
    !phone?.trim() ||
    !businessAddress?.trim() ||
    !['supplier', 'shopkeeper'].includes(role)
  ) {
    throw new Error('Email, password, profile details, and a valid account role are required.');
  }

  const { data, error } = await client.auth.signUp({
    email,
    password,
    options: {
      data: {
        full_name: fullName,
        company_name: companyName,
        phone,
        business_address: businessAddress,
        role,
      },
    },
  });
  if (error) throw error;
  return data;
}

export async function signIn({ email, password }) {
  const { data, error } = await requireSupabase().auth.signInWithPassword({
    email,
    password,
  });
  if (error) throw error;
  return data;
}

export async function signOut() {
  const { error } = await requireSupabase().auth.signOut();
  if (error) throw error;
}

export async function getCurrentProfile() {
  const client = requireSupabase();
  const { data: userData, error: userError } = await client.auth.getUser();
  if (userError) throw userError;
  if (!userData.user) return null;

  const { data, error } = await client
    .from('profiles')
    .select('*')
    .eq('id', userData.user.id)
    .single();
  if (error) throw error;
  return data;
}
