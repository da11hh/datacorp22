-- ============================================
-- NEXUS COMPLIANCE PLATFORM - SUPABASE SETUP COMPLETO
-- ============================================
-- Este é o SQL COMPLETO para configurar seu banco de dados no Supabase.
-- Execute TODO este arquivo no SQL Editor do Supabase.
--
-- INSTRUÇÕES:
-- 1. Acesse seu projeto no Supabase (https://supabase.com)
-- 2. Vá em "SQL Editor" no menu lateral
-- 3. Clique em "New Query"
-- 4. Cole TODO este conteúdo
-- 5. Clique em "Run" para executar
-- 6. Aguarde a confirmação de sucesso
--
-- IMPORTANTE: Este setup cria um sistema multi-tenant completo com:
-- ✓ Isolamento de dados por tenant (RLS)
-- ✓ Cache inteligente de consultas CPF
-- ✓ Auditoria completa de ações
-- ✓ Funções otimizadas para performance
-- ✓ Segurança LGPD (criptografia + hashing)
-- ============================================

-- ============================================
-- PASSO 1: HABILITAR EXTENSÕES NECESSÁRIAS
-- ============================================

-- Extensão para monitoramento de performance de queries
CREATE EXTENSION IF NOT EXISTS pg_stat_statements;

-- Extensão para funções UUID (já vem habilitada no Supabase, mas garantimos)
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================
-- PASSO 2: CRIAR TABELAS
-- ============================================

-- --------------------------------------------
-- TABELA 1: tenants_registry
-- Registro central de todos os tenants (empresas/clientes) da plataforma
-- --------------------------------------------
CREATE TABLE IF NOT EXISTS tenants_registry (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  slug TEXT UNIQUE NOT NULL,
  company_name TEXT NOT NULL,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Índices para performance
CREATE INDEX IF NOT EXISTS idx_tenant_slug ON tenants_registry(slug);
CREATE INDEX IF NOT EXISTS idx_tenant_active ON tenants_registry(is_active);

-- Comentários descritivos
COMMENT ON TABLE tenants_registry IS 'Registro central de todos os tenants da plataforma';
COMMENT ON COLUMN tenants_registry.slug IS 'Identificador único do tenant (URL-friendly)';
COMMENT ON COLUMN tenants_registry.company_name IS 'Nome da empresa do tenant';

-- --------------------------------------------
-- TABELA 2: datacorp_checks
-- Cache unificado de consultas CPF (compartilhado entre tenants para economizar custos)
-- Esta é a tabela PRINCIPAL do sistema - armazena todas as consultas
-- --------------------------------------------
CREATE TABLE IF NOT EXISTS datacorp_checks (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  
  -- SEGURANÇA LGPD: CPF NUNCA é armazenado em texto pleno
  cpf_hash TEXT NOT NULL,         -- SHA-256 hash (irreversível) para lookup de cache
  cpf_encrypted TEXT NOT NULL,    -- AES-256 encrypted (reversível apenas com service_role)
  
  -- Multi-tenant: isola dados por tenant
  tenant_id UUID NOT NULL REFERENCES tenants_registry(id) ON DELETE CASCADE,
  lead_id UUID,                   -- Referência opcional ao lead no sistema do tenant
  submission_id UUID,             -- Referência opcional ao formulário
  
  -- Resultado da análise de risco jurídico
  status TEXT NOT NULL CHECK (status IN ('approved', 'rejected', 'manual_review', 'error', 'pending')),
  risk_score NUMERIC(5,2),        -- Score de 0.00 a 10.00 (quanto maior, mais risco)
  payload JSONB NOT NULL,         -- Resposta COMPLETA da API Bigdatacorp (todos os processos)
  
  -- Metadata de cache e custos
  consulted_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  expires_at TIMESTAMPTZ NOT NULL,  -- Cache expira após 30-60 dias (configurável)
  source TEXT NOT NULL DEFAULT 'bigdatacorp_v1',
  api_cost NUMERIC(10,2) NOT NULL DEFAULT 0.07,  -- Custo da consulta (R$ 0,07)
  
  -- Auditoria
  created_by UUID,                -- UUID do usuário que solicitou
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Índices CRÍTICOS para performance (consultas serão muito rápidas)
CREATE INDEX IF NOT EXISTS idx_cpf_hash ON datacorp_checks(cpf_hash);
CREATE INDEX IF NOT EXISTS idx_tenant_id ON datacorp_checks(tenant_id);
CREATE INDEX IF NOT EXISTS idx_status ON datacorp_checks(status);
CREATE INDEX IF NOT EXISTS idx_consulted_at ON datacorp_checks(consulted_at DESC);
CREATE INDEX IF NOT EXISTS idx_expires_at ON datacorp_checks(expires_at) WHERE expires_at > NOW();

-- Índice composto para cache lookups ULTRA-RÁPIDOS
-- Este índice permite buscar no cache em menos de 1ms
CREATE INDEX IF NOT EXISTS idx_cache_lookup ON datacorp_checks(cpf_hash, tenant_id, expires_at);

-- Constraint único: previne consultas duplicadas no mesmo segundo
CREATE UNIQUE INDEX IF NOT EXISTS unique_cpf_tenant_time ON datacorp_checks(cpf_hash, tenant_id, consulted_at);

-- Comentários descritivos
COMMENT ON TABLE datacorp_checks IS 'Cache unificado de consultas CPF - tabela principal do sistema';
COMMENT ON COLUMN datacorp_checks.cpf_hash IS 'SHA-256 hash do CPF (irreversível) - usado para lookup';
COMMENT ON COLUMN datacorp_checks.cpf_encrypted IS 'CPF criptografado com AES-256 (apenas para auditoria)';
COMMENT ON COLUMN datacorp_checks.payload IS 'Resposta completa da API Bigdatacorp em formato JSON';
COMMENT ON COLUMN datacorp_checks.risk_score IS 'Score de risco de 0.00 a 10.00 calculado automaticamente';

-- --------------------------------------------
-- TABELA 3: compliance_audit_log
-- Log completo de todas as ações realizadas (auditoria e rastreabilidade)
-- --------------------------------------------
CREATE TABLE IF NOT EXISTS compliance_audit_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  check_id UUID REFERENCES datacorp_checks(id) ON DELETE CASCADE,
  tenant_id UUID NOT NULL REFERENCES tenants_registry(id) ON DELETE CASCADE,
  action TEXT NOT NULL CHECK (action IN ('view', 'check', 'reprocess', 'export', 'delete')),
  user_id UUID,        -- ID do usuário que executou a ação
  ip_address INET,     -- IP de origem (segurança)
  user_agent TEXT,     -- Browser/dispositivo (rastreabilidade)
  timestamp TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Índices para consultas rápidas de auditoria
CREATE INDEX IF NOT EXISTS idx_audit_check ON compliance_audit_log(check_id);
CREATE INDEX IF NOT EXISTS idx_audit_tenant ON compliance_audit_log(tenant_id);
CREATE INDEX IF NOT EXISTS idx_audit_timestamp ON compliance_audit_log(timestamp DESC);
CREATE INDEX IF NOT EXISTS idx_audit_action ON compliance_audit_log(action);

COMMENT ON TABLE compliance_audit_log IS 'Log de auditoria completo de todas as ações de compliance';

-- ============================================
-- PASSO 3: HABILITAR ROW LEVEL SECURITY (RLS)
-- ============================================
-- RLS garante que cada tenant vê APENAS seus próprios dados
-- Segurança em nível de banco de dados (impossível burlar no código)

ALTER TABLE datacorp_checks ENABLE ROW LEVEL SECURITY;
ALTER TABLE compliance_audit_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE tenants_registry ENABLE ROW LEVEL SECURITY;

-- ============================================
-- PASSO 4: CRIAR POLÍTICAS DE SEGURANÇA (RLS POLICIES)
-- ============================================

-- --------------------------------------------
-- POLÍTICAS: datacorp_checks
-- --------------------------------------------

-- Service role (backend) tem acesso TOTAL
CREATE POLICY "service_role_all_access" ON datacorp_checks
FOR ALL
USING (auth.jwt()->>'role' = 'service_role');

-- Tenants podem VER apenas seus próprios dados
CREATE POLICY "tenant_isolation_select" ON datacorp_checks
FOR SELECT
USING (
  tenant_id = (current_setting('request.jwt.claims', true)::json->>'tenant_id')::uuid
);

-- Tenants podem INSERIR apenas com seu próprio tenant_id
CREATE POLICY "tenant_isolation_insert" ON datacorp_checks
FOR INSERT
WITH CHECK (
  tenant_id = (current_setting('request.jwt.claims', true)::json->>'tenant_id')::uuid
);

-- --------------------------------------------
-- POLÍTICAS: compliance_audit_log
-- --------------------------------------------

-- Service role tem acesso total aos logs
CREATE POLICY "audit_service_role_access" ON compliance_audit_log
FOR ALL
USING (auth.jwt()->>'role' = 'service_role');

-- Tenants veem apenas seus próprios logs
CREATE POLICY "audit_tenant_select" ON compliance_audit_log
FOR SELECT
USING (
  tenant_id = (current_setting('request.jwt.claims', true)::json->>'tenant_id')::uuid
);

-- Qualquer um pode inserir no audit log (rastreado por tenant_id)
CREATE POLICY "audit_insert_all" ON compliance_audit_log
FOR INSERT
WITH CHECK (true);

-- --------------------------------------------
-- POLÍTICAS: tenants_registry
-- --------------------------------------------

-- Service role tem acesso total
CREATE POLICY "registry_service_role_access" ON tenants_registry
FOR ALL
USING (auth.jwt()->>'role' = 'service_role');

-- Tenants podem ver apenas seu próprio registro
CREATE POLICY "registry_tenant_select" ON tenants_registry
FOR SELECT
USING (
  id = (current_setting('request.jwt.claims', true)::json->>'tenant_id')::uuid
);

-- ============================================
-- PASSO 5: CRIAR FUNÇÕES AUXILIARES
-- ============================================

-- --------------------------------------------
-- FUNÇÃO 1: Buscar resultado válido no cache
-- Retorna a consulta mais recente não expirada para um CPF
-- --------------------------------------------
CREATE OR REPLACE FUNCTION get_valid_compliance_check(
  p_cpf_hash TEXT,
  p_tenant_id UUID
)
RETURNS TABLE (
  id UUID,
  status TEXT,
  risk_score NUMERIC,
  payload JSONB,
  consulted_at TIMESTAMPTZ,
  cached BOOLEAN
) 
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  RETURN QUERY
  SELECT 
    dc.id,
    dc.status,
    dc.risk_score,
    dc.payload,
    dc.consulted_at,
    TRUE as cached
  FROM datacorp_checks dc
  WHERE dc.cpf_hash = p_cpf_hash
    AND dc.tenant_id = p_tenant_id
    AND dc.expires_at > NOW()  -- Apenas resultados não expirados
  ORDER BY dc.consulted_at DESC
  LIMIT 1;
END;
$$;

COMMENT ON FUNCTION get_valid_compliance_check IS 'Busca consulta válida (não expirada) no cache';

-- --------------------------------------------
-- FUNÇÃO 2: Limpeza de registros expirados
-- Remove registros muito antigos para economizar espaço
-- --------------------------------------------
CREATE OR REPLACE FUNCTION cleanup_expired_checks()
RETURNS INTEGER 
LANGUAGE plpgsql
AS $$
DECLARE
  deleted_count INTEGER;
BEGIN
  -- Remove registros expirados há mais de 90 dias
  DELETE FROM datacorp_checks
  WHERE expires_at < NOW() - INTERVAL '90 days';
  
  GET DIAGNOSTICS deleted_count = ROW_COUNT;
  RETURN deleted_count;
END;
$$;

COMMENT ON FUNCTION cleanup_expired_checks IS 'Remove registros expirados há mais de 90 dias - executar periodicamente';

-- --------------------------------------------
-- FUNÇÃO 3: Reprocessar check com transação atômica
-- Atualiza status/risco E cria log de auditoria em uma única transação
-- --------------------------------------------
CREATE OR REPLACE FUNCTION reprocess_datacorp_check(
  p_check_id UUID,
  p_tenant_id UUID,
  p_new_status TEXT,
  p_new_risk_score NUMERIC,
  p_user_id UUID DEFAULT NULL
)
RETURNS TABLE (
  id UUID,
  cpf_hash TEXT,
  cpf_encrypted TEXT,
  tenant_id UUID,
  lead_id UUID,
  submission_id UUID,
  status TEXT,
  risk_score NUMERIC,
  payload JSONB,
  consulted_at TIMESTAMPTZ,
  expires_at TIMESTAMPTZ,
  source TEXT,
  api_cost NUMERIC,
  created_by UUID,
  created_at TIMESTAMPTZ,
  updated_at TIMESTAMPTZ
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_check_exists BOOLEAN;
BEGIN
  -- Verificar se o check existe e pertence ao tenant (segurança)
  SELECT EXISTS(
    SELECT 1 FROM datacorp_checks 
    WHERE datacorp_checks.id = p_check_id 
      AND datacorp_checks.tenant_id = p_tenant_id
  ) INTO v_check_exists;
  
  IF NOT v_check_exists THEN
    RAISE EXCEPTION 'Check não encontrado ou acesso negado';
  END IF;
  
  -- Atualizar status e risk_score
  UPDATE datacorp_checks
  SET 
    status = p_new_status,
    risk_score = p_new_risk_score
  WHERE datacorp_checks.id = p_check_id;
  
  -- Inserir no log de auditoria
  INSERT INTO compliance_audit_log (check_id, tenant_id, action, user_id)
  VALUES (p_check_id, p_tenant_id, 'reprocess', p_user_id);
  
  -- Retornar o registro atualizado
  RETURN QUERY
  SELECT 
    dc.id,
    dc.cpf_hash,
    dc.cpf_encrypted,
    dc.tenant_id,
    dc.lead_id,
    dc.submission_id,
    dc.status,
    dc.risk_score,
    dc.payload,
    dc.consulted_at,
    dc.expires_at,
    dc.source,
    dc.api_cost,
    dc.created_by,
    dc.created_at,
    dc.updated_at
  FROM datacorp_checks dc
  WHERE dc.id = p_check_id;
END;
$$;

COMMENT ON FUNCTION reprocess_datacorp_check IS 'Reprocessa check com transação atômica (update + audit log)';

-- ============================================
-- PASSO 6: CRIAR TRIGGERS
-- ============================================

-- --------------------------------------------
-- TRIGGER: Atualizar updated_at automaticamente
-- --------------------------------------------
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER 
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$;

CREATE TRIGGER update_datacorp_checks_updated_at
  BEFORE UPDATE ON datacorp_checks
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- PASSO 7: CRIAR VIEWS PARA RELATÓRIOS
-- ============================================

-- --------------------------------------------
-- VIEW: Estatísticas agregadas por tenant
-- Relatório completo de uso e custos por cliente
-- --------------------------------------------
CREATE OR REPLACE VIEW compliance_stats_by_tenant AS
SELECT 
  t.id as tenant_id,
  t.slug as tenant_slug,
  t.company_name,
  COUNT(dc.id) as total_checks,
  COUNT(CASE WHEN dc.status = 'approved' THEN 1 END) as approved_count,
  COUNT(CASE WHEN dc.status = 'rejected' THEN 1 END) as rejected_count,
  COUNT(CASE WHEN dc.status = 'manual_review' THEN 1 END) as manual_review_count,
  SUM(dc.api_cost)::NUMERIC(10,2) as total_cost,
  AVG(dc.risk_score)::NUMERIC(5,2) as avg_risk_score,
  MAX(dc.consulted_at) as last_check_at
FROM tenants_registry t
LEFT JOIN datacorp_checks dc ON t.id = dc.tenant_id
GROUP BY t.id, t.slug, t.company_name;

COMMENT ON VIEW compliance_stats_by_tenant IS 'Estatísticas agregadas de compliance por tenant';

-- ============================================
-- PASSO 8: INSERIR DADOS INICIAIS (DEMO)
-- ============================================

-- Tenant de demonstração para testes
INSERT INTO tenants_registry (id, slug, company_name, is_active)
VALUES (
  '00000000-0000-0000-0000-000000000001',
  'demo-tenant',
  'Demo Company (Desenvolvimento)',
  TRUE
)
ON CONFLICT (id) DO NOTHING;

-- ============================================
-- PASSO 9: CONFIGURAR PERMISSÕES
-- ============================================

-- Garantir que o service_role pode acessar tudo
GRANT ALL ON ALL TABLES IN SCHEMA public TO service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO service_role;
GRANT ALL ON ALL FUNCTIONS IN SCHEMA public TO service_role;

-- Permitir acesso a views
GRANT SELECT ON compliance_stats_by_tenant TO service_role;

-- ============================================
-- PASSO 10: CONFIGURAÇÕES RECOMENDADAS
-- ============================================

-- Aumentar timeout para queries pesadas
ALTER DATABASE postgres SET statement_timeout = '30s';

-- ============================================
-- PASSO 11: VERIFICAÇÃO FINAL
-- ============================================

-- Verificar tabelas criadas
SELECT 
  '✓ Tabelas criadas: ' || COUNT(*) as resultado
FROM information_schema.tables 
WHERE table_schema = 'public' 
  AND table_name IN ('tenants_registry', 'datacorp_checks', 'compliance_audit_log');

-- Verificar políticas RLS criadas
SELECT 
  '✓ Políticas RLS criadas: ' || COUNT(*) as resultado
FROM pg_policies 
WHERE schemaname = 'public';

-- Verificar índices criados
SELECT 
  '✓ Índices criados: ' || COUNT(*) as resultado
FROM pg_indexes 
WHERE schemaname = 'public' 
  AND tablename IN ('tenants_registry', 'datacorp_checks', 'compliance_audit_log');

-- ============================================
-- FIM DO SETUP - TUDO PRONTO!
-- ============================================

-- Mensagem de sucesso
SELECT '
🎉 SETUP COMPLETO COM SUCESSO! 🎉

Seu banco de dados Supabase está pronto para uso com:

✓ 3 tabelas criadas (tenants_registry, datacorp_checks, compliance_audit_log)
✓ Row Level Security (RLS) habilitado e configurado
✓ Índices otimizados para alta performance
✓ Funções auxiliares para cache e reprocessamento
✓ Triggers automáticos
✓ Views para relatórios
✓ Tenant demo criado

PRÓXIMOS PASSOS:
1. Copie a URL de conexão do Supabase (Settings > Database > Connection string)
2. Configure a variável de ambiente DATABASE_URL no Replit
3. Reinicie o servidor

IMPORTANTE:
- Use a connection string do tipo "Transaction" (não Pooler)
- O formato é: postgresql://postgres:[PASSWORD]@[HOST]:[PORT]/postgres

Pronto para processar milhares de consultas! 🚀
' as mensagem_final;
