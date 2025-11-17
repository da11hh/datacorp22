-- ============================================
-- CORREÇÃO: Políticas RLS para Service Role
-- ============================================
-- Execute este SQL no Supabase para corrigir as permissões
-- Isso permite que o backend (usando service_role key) tenha acesso total
-- ============================================

-- PASSO 1: Remover políticas antigas que estão bloqueando
DROP POLICY IF EXISTS "service_role_all_access" ON datacorp_checks;
DROP POLICY IF EXISTS "tenant_isolation_select" ON datacorp_checks;
DROP POLICY IF EXISTS "tenant_isolation_insert" ON datacorp_checks;
DROP POLICY IF EXISTS "audit_service_role_access" ON compliance_audit_log;
DROP POLICY IF EXISTS "audit_tenant_select" ON compliance_audit_log;
DROP POLICY IF EXISTS "audit_insert_all" ON compliance_audit_log;
DROP POLICY IF EXISTS "registry_service_role_access" ON tenants_registry;
DROP POLICY IF EXISTS "registry_tenant_select" ON tenants_registry;

-- PASSO 2: Criar políticas corretas para service_role

-- ============================================
-- TENANTS_REGISTRY: Service role tem acesso total
-- ============================================

-- Service role bypassa RLS automaticamente (sem checagens)
CREATE POLICY "bypass_rls_for_service_role" ON tenants_registry
FOR ALL
TO service_role
USING (true)
WITH CHECK (true);

-- Usuários autenticados podem ver apenas seu tenant
CREATE POLICY "users_own_tenant" ON tenants_registry
FOR SELECT
TO authenticated
USING (
  id = (auth.jwt()->>'tenant_id')::uuid
);

-- ============================================
-- DATACORP_CHECKS: Service role tem acesso total
-- ============================================

CREATE POLICY "bypass_rls_for_service_role" ON datacorp_checks
FOR ALL
TO service_role
USING (true)
WITH CHECK (true);

-- Usuários autenticados veem apenas dados do seu tenant
CREATE POLICY "users_own_checks" ON datacorp_checks
FOR SELECT
TO authenticated
USING (
  tenant_id = (auth.jwt()->>'tenant_id')::uuid
);

-- ============================================
-- COMPLIANCE_AUDIT_LOG: Service role tem acesso total
-- ============================================

CREATE POLICY "bypass_rls_for_service_role" ON compliance_audit_log
FOR ALL
TO service_role
USING (true)
WITH CHECK (true);

-- Usuários autenticados veem apenas logs do seu tenant
CREATE POLICY "users_own_audit_logs" ON compliance_audit_log
FOR SELECT
TO authenticated
USING (
  tenant_id = (auth.jwt()->>'tenant_id')::uuid
);

-- Qualquer um pode inserir audit logs
CREATE POLICY "anyone_can_insert_audit" ON compliance_audit_log
FOR INSERT
TO authenticated
WITH CHECK (true);

-- ============================================
-- VERIFICAÇÃO
-- ============================================

-- Verificar políticas criadas
SELECT 
  schemaname,
  tablename,
  policyname,
  roles,
  cmd,
  qual,
  with_check
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename IN ('tenants_registry', 'datacorp_checks', 'compliance_audit_log')
ORDER BY tablename, policyname;

-- ============================================
-- FIM DA CORREÇÃO
-- ============================================

SELECT '
✅ CORREÇÃO APLICADA COM SUCESSO!

As políticas RLS foram corrigidas para:
- Service role tem acesso TOTAL (bypass RLS)
- Usuários autenticados veem apenas dados do seu tenant
- Segurança multi-tenant mantida

Agora o backend pode criar tenants e consultas normalmente!
' as mensagem_final;
