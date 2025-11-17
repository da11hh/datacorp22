-- ============================================
-- MIGRATION: Adicionar origin_check_id para rastreamento de cache global
-- Data: 2025-11-14
-- Objetivo: Permitir economia de 100% quando reutilizar cache entre tenants
-- ============================================

-- Adicionar coluna origin_check_id se não existir
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'datacorp_checks' 
        AND column_name = 'origin_check_id'
    ) THEN
        ALTER TABLE datacorp_checks 
        ADD COLUMN origin_check_id UUID REFERENCES datacorp_checks(id);
        
        CREATE INDEX idx_origin_check_id ON datacorp_checks(origin_check_id);
        
        RAISE NOTICE 'Coluna origin_check_id adicionada com sucesso!';
    ELSE
        RAISE NOTICE 'Coluna origin_check_id já existe!';
    END IF;
END$$;

-- ============================================
-- VERIFICAÇÃO FINAL
-- ============================================
SELECT 
    table_name,
    column_name,
    data_type,
    is_nullable
FROM information_schema.columns
WHERE table_name = 'datacorp_checks'
AND column_name = 'origin_check_id';
