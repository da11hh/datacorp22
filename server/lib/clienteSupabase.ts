import { createClient, SupabaseClient } from '@supabase/supabase-js';
import { log } from '../vite';

const CLIENTE_URL = process.env.REACT_APP_SUPABASE_URL;
const CLIENTE_ANON_KEY = process.env.REACT_APP_SUPABASE_ANON_KEY;

let clienteSupabaseClient: SupabaseClient | null = null;

export function getClienteSupabase(): SupabaseClient {
  if (clienteSupabaseClient) {
    return clienteSupabaseClient;
  }

  if (!CLIENTE_URL || !CLIENTE_ANON_KEY) {
    log('⚠️  Supabase do CLIENTE não configurado. Configure REACT_APP_SUPABASE_URL e REACT_APP_SUPABASE_ANON_KEY nas secrets.');
    throw new Error(
      'Supabase do CLIENTE não configurado. Para usar a automação de forms, configure as credenciais do banco do cliente.'
    );
  }

  clienteSupabaseClient = createClient(CLIENTE_URL, CLIENTE_ANON_KEY, {
    auth: {
      autoRefreshToken: false,
      persistSession: false
    }
  });

  log('✅ Supabase do CLIENTE conectado');
  return clienteSupabaseClient;
}

export function isClienteSupabaseConfigured(): boolean {
  return !!CLIENTE_URL && !!CLIENTE_ANON_KEY;
}

export interface FormSubmission {
  id: string;
  contact_cpf?: string;
  contact_name?: string;
  contact_email?: string;
  passed?: boolean;
  answers?: any;
  created_at?: string;
  updated_at?: string;
  [key: string]: any;
}

export async function fetchApprovedSubmissions(limit = 50): Promise<FormSubmission[]> {
  try {
    const supabase = getClienteSupabase();
    
    const { data, error } = await supabase
      .from('form_submissions')
      .select('*')
      .eq('passed', true)
      .order('created_at', { ascending: false })
      .limit(limit);

    if (error) {
      log(`❌ Erro ao buscar submissions aprovadas: ${error.message}`);
      throw new Error(`Falha ao buscar submissions: ${error.message}`);
    }

    log(`✅ Buscadas ${data?.length || 0} submissions aprovadas`);
    return data || [];
  } catch (error: any) {
    log(`❌ Exceção ao buscar submissions: ${error.message}`);
    throw error;
  }
}

export async function getSubmissionById(id: string): Promise<FormSubmission | null> {
  try {
    const supabase = getClienteSupabase();
    
    const { data, error } = await supabase
      .from('form_submissions')
      .select('*')
      .eq('id', id)
      .single();

    if (error) {
      if (error.code === 'PGRST116') {
        log(`⚠️ Submission não encontrada: ${id}`);
        return null;
      }
      log(`❌ Erro ao buscar submission ${id}: ${error.message}`);
      throw new Error(`Falha ao buscar submission: ${error.message}`);
    }

    log(`✅ Submission encontrada: ${id}`);
    return data;
  } catch (error: any) {
    log(`❌ Exceção ao buscar submission ${id}: ${error.message}`);
    throw error;
  }
}

export async function getAllSubmissions(limit = 100): Promise<FormSubmission[]> {
  try {
    const supabase = getClienteSupabase();
    
    const { data, error } = await supabase
      .from('form_submissions')
      .select('*')
      .order('created_at', { ascending: false })
      .limit(limit);

    if (error) {
      log(`❌ Erro ao buscar todas submissions: ${error.message}`);
      throw new Error(`Falha ao buscar submissions: ${error.message}`);
    }

    log(`✅ Buscadas ${data?.length || 0} submissions totais`);
    return data || [];
  } catch (error: any) {
    log(`❌ Exceção ao buscar submissions: ${error.message}`);
    throw error;
  }
}
