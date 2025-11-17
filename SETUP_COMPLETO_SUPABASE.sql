-- =====================================================
-- SETUP COMPLETO DO SUPABASE MASTER
-- =====================================================
-- Execute este SQL COMPLETO no Supabase SQL Editor
-- =====================================================

-- 1. CRIAR TABELAS (se não existirem)
-- =====================================================

CREATE TABLE IF NOT EXISTS tenants_registry (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  slug TEXT NOT NULL UNIQUE,
  company_name TEXT NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_tenant_slug ON tenants_registry(slug);
CREATE INDEX IF NOT EXISTS idx_tenant_active ON tenants_registry(is_active);

CREATE TABLE IF NOT EXISTS datacorp_checks (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  cpf_hash TEXT NOT NULL,
  cpf_encrypted TEXT NOT NULL,
  tenant_id UUID NOT NULL REFERENCES tenants_registry(id) ON DELETE CASCADE,
  lead_id UUID,
  submission_id UUID,
  status TEXT NOT NULL DEFAULT 'pending',
  risk_score NUMERIC(5, 2),
  payload JSONB NOT NULL,
  consulted_at TIMESTAMP NOT NULL DEFAULT NOW(),
  expires_at TIMESTAMP NOT NULL,
  source TEXT NOT NULL DEFAULT 'bigdatacorp_v1',
  api_cost NUMERIC(10, 2) NOT NULL DEFAULT 0.07,
  created_by UUID,
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_cpf_hash ON datacorp_checks(cpf_hash);
CREATE INDEX IF NOT EXISTS idx_tenant_id ON datacorp_checks(tenant_id);
CREATE INDEX IF NOT EXISTS idx_status ON datacorp_checks(status);
CREATE INDEX IF NOT EXISTS idx_consulted_at ON datacorp_checks(consulted_at);
CREATE INDEX IF NOT EXISTS idx_expires_at ON datacorp_checks(expires_at);
CREATE INDEX IF NOT EXISTS idx_cache_lookup ON datacorp_checks(tenant_id, cpf_hash, expires_at);
CREATE UNIQUE INDEX IF NOT EXISTS unique_cpf_tenant_time ON datacorp_checks(cpf_hash, tenant_id, consulted_at);

CREATE TABLE IF NOT EXISTS compliance_audit_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  check_id UUID REFERENCES datacorp_checks(id) ON DELETE CASCADE,
  tenant_id UUID NOT NULL REFERENCES tenants_registry(id) ON DELETE CASCADE,
  action TEXT NOT NULL,
  user_id UUID,
  ip_address TEXT,
  user_agent TEXT,
  timestamp TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_audit_check ON compliance_audit_log(check_id);
CREATE INDEX IF NOT EXISTS idx_audit_tenant ON compliance_audit_log(tenant_id);
CREATE INDEX IF NOT EXISTS idx_audit_timestamp ON compliance_audit_log(timestamp);
CREATE INDEX IF NOT EXISTS idx_audit_action ON compliance_audit_log(action);

-- 2. INSERIR TENANT DEMO (se não existir)
-- =====================================================

INSERT INTO tenants_registry (id, slug, company_name, is_active)
VALUES ('00000000-0000-0000-0000-000000000001', 'demo-tenant', 'Demo Company (Desenvolvimento)', true)
ON CONFLICT (id) DO NOTHING;

-- 3. REMOVER POLÍTICAS RLS ANTIGAS
-- =====================================================

DROP POLICY IF EXISTS "service_role_all_tenants_registry" ON tenants_registry;
DROP POLICY IF EXISTS "service_role_all_datacorp_checks" ON datacorp_checks;
DROP POLICY IF EXISTS "service_role_all_compliance_audit_log" ON compliance_audit_log;
DROP POLICY IF EXISTS "tenants_isolation" ON tenants_registry;
DROP POLICY IF EXISTS "datacorp_checks_isolation" ON datacorp_checks;
DROP POLICY IF EXISTS "audit_log_isolation" ON compliance_audit_log;
DROP POLICY IF EXISTS "service_role_full_access_tenants" ON tenants_registry;
DROP POLICY IF EXISTS "service_role_full_access_checks" ON datacorp_checks;
DROP POLICY IF EXISTS "service_role_full_access_audit" ON compliance_audit_log;
DROP POLICY IF EXISTS "users_can_view_own_tenant" ON tenants_registry;
DROP POLICY IF EXISTS "users_can_view_tenant_checks" ON datacorp_checks;
DROP POLICY IF EXISTS "users_can_view_tenant_audit" ON compliance_audit_log;
DROP POLICY IF EXISTS "users_can_view_tenants" ON tenants_registry;
DROP POLICY IF EXISTS "users_can_view_checks" ON datacorp_checks;
DROP POLICY IF EXISTS "users_can_view_audit" ON compliance_audit_log;

-- 4. DESABILITAR E REABILITAR RLS
-- =====================================================

ALTER TABLE tenants_registry DISABLE ROW LEVEL SECURITY;
ALTER TABLE datacorp_checks DISABLE ROW LEVEL SECURITY;
ALTER TABLE compliance_audit_log DISABLE ROW LEVEL SECURITY;

ALTER TABLE tenants_registry ENABLE ROW LEVEL SECURITY;
ALTER TABLE datacorp_checks ENABLE ROW LEVEL SECURITY;
ALTER TABLE compliance_audit_log ENABLE ROW LEVEL SECURITY;

-- 5. CRIAR POLÍTICAS PERMISSIVAS PARA SERVICE_ROLE
-- =====================================================

CREATE POLICY "service_role_full_access_tenants"
ON tenants_registry
FOR ALL
TO service_role
USING (true)
WITH CHECK (true);

CREATE POLICY "service_role_full_access_checks"
ON datacorp_checks
FOR ALL
TO service_role
USING (true)
WITH CHECK (true);

CREATE POLICY "service_role_full_access_audit"
ON compliance_audit_log
FOR ALL
TO service_role
USING (true)
WITH CHECK (true);

-- 6. POLÍTICAS PARA AUTHENTICATED USERS
-- =====================================================

CREATE POLICY "users_can_view_tenants"
ON tenants_registry
FOR SELECT
TO authenticated
USING (true);

CREATE POLICY "users_can_view_checks"
ON datacorp_checks
FOR SELECT
TO authenticated
USING (true);

CREATE POLICY "users_can_view_audit"
ON compliance_audit_log
FOR SELECT
TO authenticated
USING (true);

-- 7. VERIFICAR RESULTADO
-- =====================================================

-- Verificar se o tenant foi criado
SELECT * FROM tenants_registry WHERE id = '00000000-0000-0000-0000-000000000001';

-- Verificar políticas criadas
SELECT schemaname, tablename, policyname, roles, cmd
FROM pg_policies
WHERE tablename IN ('tenants_registry', 'datacorp_checks', 'compliance_audit_log')
ORDER BY tablename, policyname;

-- ✅ Você deve ver:
-- - 1 tenant (demo-tenant)
-- - 6 políticas (3 para service_role, 3 para authenticated)
