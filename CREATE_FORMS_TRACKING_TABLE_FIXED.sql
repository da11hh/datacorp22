-- ============================================
-- CRIAR TABELA DE TRACKING DE FORMS NO SUPABASE MASTER
-- ============================================
-- Execute este SQL no painel do Supabase Master
-- SQL Editor → New Query → Copiar e colar → Run

-- 1. Criar tabela form_submissions_compliance_tracking
CREATE TABLE IF NOT EXISTS public.form_submissions_compliance_tracking (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  submission_id TEXT NOT NULL UNIQUE,
  check_id UUID REFERENCES public.datacorp_checks(id),
  tenant_id UUID NOT NULL REFERENCES public.tenants_registry(id) ON DELETE CASCADE,
  status TEXT NOT NULL DEFAULT 'pending',
  processed_at TIMESTAMPTZ,
  last_attempt_at TIMESTAMPTZ,
  error_message TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. Criar índices para performance
CREATE INDEX IF NOT EXISTS idx_submission_id ON public.form_submissions_compliance_tracking(submission_id);
CREATE INDEX IF NOT EXISTS idx_forms_tenant_id ON public.form_submissions_compliance_tracking(tenant_id);
CREATE INDEX IF NOT EXISTS idx_forms_status ON public.form_submissions_compliance_tracking(status);
CREATE INDEX IF NOT EXISTS idx_forms_status_last_attempt ON public.form_submissions_compliance_tracking(status, last_attempt_at);

-- 3. Habilitar Row Level Security (RLS)
ALTER TABLE public.form_submissions_compliance_tracking ENABLE ROW LEVEL SECURITY;

-- 4. Política para service_role (bypass RLS - usado pelo backend)
CREATE POLICY "Service role can do everything"
  ON public.form_submissions_compliance_tracking
  FOR ALL
  TO service_role
  USING (true)
  WITH CHECK (true);

-- 5. Política básica para usuários autenticados
-- Nota: Como não temos tabela 'users' no Supabase Master, 
-- essa política permite visualização apenas com tenant_id válido
CREATE POLICY "Users can view tracking with valid tenant"
  ON public.form_submissions_compliance_tracking
  FOR SELECT
  TO authenticated
  USING (tenant_id IS NOT NULL);

-- ============================================
-- VERIFICAÇÃO
-- ============================================
-- Após executar, verifique se a tabela foi criada:
SELECT table_name 
FROM information_schema.tables 
WHERE table_schema = 'public' 
AND table_name = 'form_submissions_compliance_tracking';

-- Verificar políticas RLS:
SELECT * FROM pg_policies 
WHERE tablename = 'form_submissions_compliance_tracking';

-- Verificar estrutura completa da tabela:
SELECT 
  column_name, 
  data_type, 
  is_nullable,
  column_default
FROM information_schema.columns
WHERE table_schema = 'public' 
  AND table_name = 'form_submissions_compliance_tracking'
ORDER BY ordinal_position;
