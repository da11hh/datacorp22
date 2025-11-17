-- ============================================
-- CRIAR TABELA USERS NO SUPABASE MASTER
-- ============================================
-- Execute este SQL no SQL Editor do Supabase Master
-- (https://supabase.com/dashboard/project/YOUR_PROJECT/sql/new)

-- Criar tabela users
CREATE TABLE IF NOT EXISTS public.users (
  id UUID PRIMARY KEY,
  email TEXT NOT NULL UNIQUE,
  tenant_id UUID NOT NULL REFERENCES public.tenants_registry(id) ON DELETE CASCADE,
  name TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Criar índices para performance
CREATE INDEX IF NOT EXISTS idx_user_email ON public.users(email);
CREATE INDEX IF NOT EXISTS idx_user_tenant ON public.users(tenant_id);

-- Comentários descritivos
COMMENT ON TABLE public.users IS 'Usuários da plataforma (integrado com Supabase Auth)';
COMMENT ON COLUMN public.users.id IS 'UUID do usuário (mesmo ID do Supabase Auth)';
COMMENT ON COLUMN public.users.email IS 'Email do usuário';
COMMENT ON COLUMN public.users.tenant_id IS 'Tenant ao qual o usuário pertence';
COMMENT ON COLUMN public.users.name IS 'Nome do usuário';

-- Habilitar RLS (Row Level Security)
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;

-- Policy: Usuários podem ver apenas seus próprios dados
CREATE POLICY "Users can view own data" ON public.users
  FOR SELECT USING (auth.uid() = id);

-- Policy: Service role pode fazer tudo (para backend)
CREATE POLICY "Service role can do everything" ON public.users
  FOR ALL USING (true);

-- ============================================
-- VERIFICAÇÃO
-- ============================================
-- Após executar, verifique se a tabela foi criada:
-- SELECT * FROM public.users;
