-- =====================================================
-- DESABILITAR RLS PARA DESENVOLVIMENTO
-- =====================================================
-- Este SQL desabilita COMPLETAMENTE o RLS para permitir
-- que o backend salve dados sem bloqueios
-- =====================================================

-- 1. DESABILITAR RLS COMPLETAMENTE (para desenvolvimento)
ALTER TABLE IF EXISTS tenants_registry DISABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS datacorp_checks DISABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS compliance_audit_log DISABLE ROW LEVEL SECURITY;

-- 2. INSERIR TENANT DEMO (se não existir)
INSERT INTO tenants_registry (id, slug, company_name, is_active)
VALUES ('00000000-0000-0000-0000-000000000001', 'demo-tenant', 'Demo Company (Desenvolvimento)', true)
ON CONFLICT (id) DO NOTHING;

-- 3. VERIFICAR RESULTADO
SELECT 
  schemaname, 
  tablename, 
  rowsecurity AS rls_ativado
FROM pg_tables
WHERE tablename IN ('tenants_registry', 'datacorp_checks', 'compliance_audit_log');

-- Verificar tenant criado
SELECT * FROM tenants_registry WHERE id = '00000000-0000-0000-0000-000000000001';

-- ✅ RLS desabilitado = rowsecurity = false
-- ✅ Tenant demo criado
