-- ============================================
-- SUPABASE MESTRE - SETUP COMPLETO
-- ============================================
-- Este arquivo cont\u00e9m o schema completo para configurar o
-- Supabase MESTRE centralizado que armazena o cache de consultas
-- CPF compartilhado entre todos os tenants da plataforma.
--
-- IMPORTANTE: Execute este SQL no Supabase MESTRE, N\u00c3O no Replit!
-- ============================================

-- ============================================
-- 1. TABELA: tenants_registry
-- Registro de todos os tenants da plataforma
-- ============================================
CREATE TABLE IF NOT EXISTS tenants_registry (
  tenant_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_slug TEXT UNIQUE NOT NULL,
  company_name TEXT NOT NULL,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_tenant_slug ON tenants_registry(tenant_slug);
CREATE INDEX IF NOT EXISTS idx_tenant_active ON tenants_registry(is_active);

COMMENT ON TABLE tenants_registry IS 'Registro central de todos os tenants da plataforma';

-- ============================================
-- 2. TABELA: datacorp_checks
-- Cache unificado de consultas CPF
-- ============================================
CREATE TABLE IF NOT EXISTS datacorp_checks (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  
  -- Identifica\u00e7\u00e3o (NUNCA armazena CPF pleno - conformidade LGPD)
  cpf_hash TEXT NOT NULL,  -- SHA-256 do CPF normalizado (para lookup)
  cpf_encrypted TEXT NOT NULL,  -- AES-256 (apenas para auditoria com service_role)
  
  -- Multi-tenant isolation
  tenant_id UUID NOT NULL REFERENCES tenants_registry(tenant_id) ON DELETE CASCADE,
  lead_id UUID,  -- Refer\u00eancia ao lead no sistema do tenant
  submission_id UUID,  -- Refer\u00eancia ao formul\u00e1rio
  
  -- Resultado da an\u00e1lise Datacorp/Bigdatacorp
  status TEXT NOT NULL CHECK (status IN ('approved', 'rejected', 'manual_review', 'error', 'pending')),
  risk_score NUMERIC(5,2),  -- 0.00 - 10.00
  payload JSONB NOT NULL,  -- Resposta COMPLETA da API
  
  -- Metadata
  consulted_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  expires_at TIMESTAMPTZ NOT NULL,  -- Cache expira ap\u00f3s N dias (padr\u00e3o: 60)
  source TEXT NOT NULL DEFAULT 'bigdatacorp_v1',
  api_cost NUMERIC(10,2) NOT NULL DEFAULT 0.05,  -- R$ 0,05 ou R$ 0,07 por consulta
  
  -- Auditoria
  created_by UUID,  -- UUID do usu\u00e1rio que solicitou
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- \u00cdndices para performance
CREATE INDEX IF NOT EXISTS idx_cpf_hash ON datacorp_checks(cpf_hash);
CREATE INDEX IF NOT EXISTS idx_tenant_id ON datacorp_checks(tenant_id);
CREATE INDEX IF NOT EXISTS idx_status ON datacorp_checks(status);
CREATE INDEX IF NOT EXISTS idx_consulted_at ON datacorp_checks(consulted_at DESC);
CREATE INDEX IF NOT EXISTS idx_expires_at ON datacorp_checks(expires_at) WHERE expires_at > NOW();

-- \u00cdndice composto para cache lookups otimizados
CREATE INDEX IF NOT EXISTS idx_cache_lookup ON datacorp_checks(cpf_hash, tenant_id, expires_at);

-- Constraint \u00fanico: previne duplicatas no mesmo momento
CREATE UNIQUE INDEX IF NOT EXISTS unique_cpf_tenant_time ON datacorp_checks(cpf_hash, tenant_id, consulted_at);

COMMENT ON TABLE datacorp_checks IS 'Cache unificado de consultas CPF com isolamento por tenant';
COMMENT ON COLUMN datacorp_checks.cpf_hash IS 'SHA-256 one-way hash para lookup (n\u00e3o revers\u00edvel)';
COMMENT ON COLUMN datacorp_checks.cpf_encrypted IS 'AES-256 encrypted CPF (revers\u00edvel apenas com service_role)';
COMMENT ON COLUMN datacorp_checks.payload IS 'Resposta completa da API Datacorp/Bigdatacorp em formato JSON';

-- ============================================
-- 3. TABELA: compliance_audit_log
-- Log de auditoria de todas as a\u00e7\u00f5es
-- ============================================
CREATE TABLE IF NOT EXISTS compliance_audit_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  check_id UUID REFERENCES datacorp_checks(id) ON DELETE CASCADE,
  tenant_id UUID NOT NULL REFERENCES tenants_registry(tenant_id) ON DELETE CASCADE,
  action TEXT NOT NULL CHECK (action IN ('view', 'check', 'reprocess', 'export', 'delete')),
  user_id UUID,
  ip_address INET,
  user_agent TEXT,
  timestamp TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_audit_check ON compliance_audit_log(check_id);
CREATE INDEX IF NOT EXISTS idx_audit_tenant ON compliance_audit_log(tenant_id);
CREATE INDEX IF NOT EXISTS idx_audit_timestamp ON compliance_audit_log(timestamp DESC);
CREATE INDEX IF NOT EXISTS idx_audit_action ON compliance_audit_log(action);

COMMENT ON TABLE compliance_audit_log IS 'Audit log completo de todas as a\u00e7\u00f5es de compliance';

-- ============================================
-- 4. ROW LEVEL SECURITY (RLS)
-- ============================================

-- Habilitar RLS em todas as tabelas
ALTER TABLE datacorp_checks ENABLE ROW LEVEL SECURITY;
ALTER TABLE compliance_audit_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE tenants_registry ENABLE ROW LEVEL SECURITY;

-- ============================================
-- POL\u00cdTICAS: datacorp_checks
-- ============================================

-- Service role tem acesso total (backend)
CREATE POLICY "service_role_all_access" ON datacorp_checks
FOR ALL
USING (auth.jwt()->>'role' = 'service_role');

-- Tenants v\u00eaem apenas seus pr\u00f3prios dados
CREATE POLICY "tenant_isolation_select" ON datacorp_checks
FOR SELECT
USING (
  tenant_id = (current_setting('request.jwt.claims', true)::json->>'tenant_id')::uuid
);

-- Tenants podem inserir apenas com seu pr\u00f3prio tenant_id
CREATE POLICY "tenant_isolation_insert" ON datacorp_checks
FOR INSERT
WITH CHECK (
  tenant_id = (current_setting('request.jwt.claims', true)::json->>'tenant_id')::uuid
);

-- ============================================
-- POL\u00cdTICAS: compliance_audit_log
-- ============================================

-- Service role tem acesso total
CREATE POLICY "audit_service_role_access" ON compliance_audit_log
FOR ALL
USING (auth.jwt()->>'role' = 'service_role');

-- Tenants v\u00eâem apenas seus pr\u00f3prios logs
CREATE POLICY "audit_tenant_select" ON compliance_audit_log
FOR SELECT
USING (
  tenant_id = (current_setting('request.jwt.claims', true)::json->>'tenant_id')::uuid
);

-- Qualquer um pode inserir audit (rastreado por tenant_id)
CREATE POLICY "audit_insert_all" ON compliance_audit_log
FOR INSERT
WITH CHECK (true);

-- ============================================
-- POL\u00cdTICAS: tenants_registry
-- ============================================

-- Service role tem acesso total
CREATE POLICY "registry_service_role_access" ON tenants_registry
FOR ALL
USING (auth.jwt()->>'role' = 'service_role');

-- Tenants podem ver apenas seu pr\u00f3prio registro
CREATE POLICY "registry_tenant_select" ON tenants_registry
FOR SELECT
USING (
  tenant_id = (current_setting('request.jwt.claims', true)::json->>'tenant_id')::uuid
);

-- ============================================
-- 5. FUN\u00c7\u00d5ES AUXILIARES
-- ============================================

-- Fun\u00e7\u00e3o: Buscar resultado v\u00e1lido no cache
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
    AND dc.expires_at > NOW()
  ORDER BY dc.consulted_at DESC
  LIMIT 1;
END;
$$;

COMMENT ON FUNCTION get_valid_compliance_check IS 'Busca resultado v\u00e1lido no cache (n\u00e3o expirado)';

-- Fun\u00e7\u00e3o: Cleanup de registros expirados
CREATE OR REPLACE FUNCTION cleanup_expired_checks()
RETURNS INTEGER 
LANGUAGE plpgsql
AS $$
DECLARE
  deleted_count INTEGER;
BEGIN
  DELETE FROM datacorp_checks
  WHERE expires_at < NOW() - INTERVAL '90 days';  -- Mant\u00e9m 90 dias de hist\u00f3rico
  
  GET DIAGNOSTICS deleted_count = ROW_COUNT;
  RETURN deleted_count;
END;
$$;

COMMENT ON FUNCTION cleanup_expired_checks IS 'Remove registros expirados h\u00e1 mais de 90 dias';

-- Função: Reprocessar check com transação atômica (update + audit log)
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
  -- Verificar se o check existe e pertence ao tenant
  SELECT EXISTS(
    SELECT 1 FROM datacorp_checks 
    WHERE datacorp_checks.id = p_check_id 
      AND datacorp_checks.tenant_id = p_tenant_id
  ) INTO v_check_exists;
  
  IF NOT v_check_exists THEN
    RAISE EXCEPTION 'Check não encontrado ou acesso negado';
  END IF;
  
  -- Atualizar status e risk_score (updated_at será atualizado automaticamente pelo trigger)
  UPDATE datacorp_checks
  SET 
    status = p_new_status,
    risk_score = p_new_risk_score
  WHERE datacorp_checks.id = p_check_id;
  
  -- Inserir audit log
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
-- 6. TRIGGERS
-- ============================================

-- Trigger: Atualizar updated_at automaticamente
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
-- 7. DADOS INICIAIS (DEMO)
-- ============================================

-- Inserir tenant demo (apenas para desenvolvimento/teste)
INSERT INTO tenants_registry (tenant_id, tenant_slug, company_name, is_active)
VALUES (
  '00000000-0000-0000-0000-000000000001',
  'demo-tenant',
  'Demo Company (Desenvolvimento)',
  TRUE
)
ON CONFLICT (tenant_id) DO NOTHING;

-- ============================================
-- 8. VIEWS PARA RELAT\u00d3RIOS
-- ============================================

-- View: Estat\u00edsticas por tenant
CREATE OR REPLACE VIEW compliance_stats_by_tenant AS
SELECT 
  t.tenant_id,
  t.tenant_slug,
  t.company_name,
  COUNT(dc.id) as total_checks,
  COUNT(CASE WHEN dc.status = 'approved' THEN 1 END) as approved_count,
  COUNT(CASE WHEN dc.status = 'rejected' THEN 1 END) as rejected_count,
  COUNT(CASE WHEN dc.status = 'manual_review' THEN 1 END) as manual_review_count,
  SUM(dc.api_cost)::NUMERIC(10,2) as total_cost,
  AVG(dc.risk_score)::NUMERIC(5,2) as avg_risk_score,
  MAX(dc.consulted_at) as last_check_at
FROM tenants_registry t
LEFT JOIN datacorp_checks dc ON t.tenant_id = dc.tenant_id
GROUP BY t.tenant_id, t.tenant_slug, t.company_name;

COMMENT ON VIEW compliance_stats_by_tenant IS 'Estat\u00edsticas agregadas de compliance por tenant';

-- ============================================
-- 9. PERMISS\u00d5ES
-- ============================================

-- Garantir que o service role pode acessar tudo
GRANT ALL ON ALL TABLES IN SCHEMA public TO service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO service_role;
GRANT ALL ON ALL FUNCTIONS IN SCHEMA public TO service_role;

-- ============================================
-- 10. CONFIGURA\u00c7\u00d5ES RECOMENDADAS
-- ============================================

-- Aumentar tempo de statement timeout para queries pesadas
ALTER DATABASE postgres SET statement_timeout = '30s';

-- Habilitar pg_stat_statements para monitoramento
CREATE EXTENSION IF NOT EXISTS pg_stat_statements;

-- ============================================
-- FIM DO SETUP
-- ============================================

-- Verificar se tudo foi criado corretamente
SELECT 
  'Tabelas criadas: ' || COUNT(*) 
FROM information_schema.tables 
WHERE table_schema = 'public' 
  AND table_name IN ('tenants_registry', 'datacorp_checks', 'compliance_audit_log');

SELECT 
  'Policies RLS criadas: ' || COUNT(*) 
FROM pg_policies 
WHERE schemaname = 'public';

SELECT 
  'Indexes criados: ' || COUNT(*) 
FROM pg_indexes 
WHERE schemaname = 'public' 
  AND tablename IN ('tenants_registry', 'datacorp_checks', 'compliance_audit_log');
