-- =====================================================
-- CORREÇÃO FINAL DAS POLÍTICAS RLS - SUPABASE MASTER
-- =====================================================
-- Execute este SQL no Supabase para permitir que o backend
-- salve consultas de CPF e histórico no Supabase Master
-- =====================================================

-- 1. REMOVER todas as políticas antigas (começar do zero)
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

-- 2. DESABILITAR RLS temporariamente para limpar
ALTER TABLE tenants_registry DISABLE ROW LEVEL SECURITY;
ALTER TABLE datacorp_checks DISABLE ROW LEVEL SECURITY;
ALTER TABLE compliance_audit_log DISABLE ROW LEVEL SECURITY;

-- 3. REABILITAR RLS
ALTER TABLE tenants_registry ENABLE ROW LEVEL SECURITY;
ALTER TABLE datacorp_checks ENABLE ROW LEVEL SECURITY;
ALTER TABLE compliance_audit_log ENABLE ROW LEVEL SECURITY;

-- 4. CRIAR POLÍTICAS PERMISSIVAS PARA SERVICE_ROLE
-- O backend usa service_role, então precisa ter acesso total

-- TENANTS_REGISTRY: Permitir tudo para service_role
CREATE POLICY "service_role_full_access_tenants"
ON tenants_registry
FOR ALL
TO service_role
USING (true)
WITH CHECK (true);

-- DATACORP_CHECKS: Permitir tudo para service_role
CREATE POLICY "service_role_full_access_checks"
ON datacorp_checks
FOR ALL
TO service_role
USING (true)
WITH CHECK (true);

-- COMPLIANCE_AUDIT_LOG: Permitir tudo para service_role
CREATE POLICY "service_role_full_access_audit"
ON compliance_audit_log
FOR ALL
TO service_role
USING (true)
WITH CHECK (true);

-- 5. POLÍTICAS PARA AUTHENTICATED USERS (opcional)
-- Permitir que usuários autenticados vejam dados

-- TENANTS: Usuários podem ver todos os tenants (sem coluna created_by)
CREATE POLICY "users_can_view_tenants"
ON tenants_registry
FOR SELECT
TO authenticated
USING (true);

-- CHECKS: Usuários podem ver checks (isolamento por tenant_id se necessário)
CREATE POLICY "users_can_view_checks"
ON datacorp_checks
FOR SELECT
TO authenticated
USING (true);

-- AUDIT LOG: Usuários podem ver logs de auditoria
CREATE POLICY "users_can_view_audit"
ON compliance_audit_log
FOR SELECT
TO authenticated
USING (true);

-- =====================================================
-- ✅ PRONTO! Agora o backend pode salvar no Supabase!
-- =====================================================

-- Verificar se as políticas foram criadas:
SELECT schemaname, tablename, policyname, roles, cmd
FROM pg_policies
WHERE tablename IN ('tenants_registry', 'datacorp_checks', 'compliance_audit_log')
ORDER BY tablename, policyname;

-- ✅ Você deve ver 6 políticas:
-- - service_role_full_access_tenants
-- - service_role_full_access_checks
-- - service_role_full_access_audit
-- - users_can_view_tenants
-- - users_can_view_checks
-- - users_can_view_audit
